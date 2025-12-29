import os
import ee
from datetime import datetime
from flask import jsonify
import functions_framework

# ------------------------------
# Load Environment Variables
# ------------------------------
EE_PROJECT = os.environ["PROJECT_ID"]
DEFAULT_START = os.environ["DEFAULT_START_DATE"]
DEFAULT_END = os.environ["DEFAULT_END_DATE"]
DATASET_ID = os.environ["DATASET_ID"]

# Initialize Earth Engine
try:
    ee.Initialize(project=EE_PROJECT)
except Exception as e:
    raise RuntimeError(f"Failed to initialize Earth Engine: {e}")


@functions_framework.http
def process_climate_data(request):
        req = request.get_json(silent=True) or {}

        region_bounds = req.get("region_bounds", [-104, 37, -94, 41])
        start_date = req.get("start_date", DEFAULT_START)
        end_date = req.get("end_date", DEFAULT_END)

        # ------------------------------
        # Region + centroid
        # ------------------------------
        region = ee.Geometry.Rectangle(region_bounds)
        centroid = region.centroid()
        lon = ee.Number(centroid.coordinates().get(0))
        lat = ee.Number(centroid.coordinates().get(1))

        # GEOGRAPHY column requires actual geometry, NOT string!
        point_geom = ee.Geometry.Point([lon, lat])

        # ------------------------------
        # MODIS Temperature
        # ------------------------------
        collection = (
            ee.ImageCollection("MODIS/061/MOD11A1")
            .filterDate(start_date, end_date)
            .filterBounds(region)
        )

        temp_day = (
            collection.select("LST_Day_1km")
            .mean().multiply(0.02).subtract(273.15)
        )
        temp_night = (
            collection.select("LST_Night_1km")
            .mean().multiply(0.02).subtract(273.15)
        )

        # ------------------------------
        # Build Feature EXACTLY matching BigQuery schema
        # ------------------------------
        feature = ee.Feature(
            point_geom,   # <-- GEOGRAPHY column
            {
                "longitude": lon,
                "latitude": lat,
                "location": point_geom,  # GEOGRAPHY type must be geometry

                "avg_day_temp_c": temp_day.reduceRegion(
                    ee.Reducer.mean(), region, 1000
                ).get("LST_Day_1km"),

                "avg_night_temp_c": temp_night.reduceRegion(
                    ee.Reducer.mean(), region, 1000
                ).get("LST_Night_1km"),

                # Nullable in schema → ok to send None
                "total_precipitation_mm": ee.Number(0).float(),
                "avg_ndvi": ee.Number(0).float(),
                "avg_evi": ee.Number(0).float(),  # always float




                # REQUIRED TIMESTAMP
                "analysis_date": ee.Date(datetime.utcnow().isoformat()),

                # REQUIRED DATE TYPE
                "analysis_period_start": ee.Date(start_date).format("YYYY-MM-dd"),
                "analysis_period_end": ee.Date(end_date).format("YYYY-MM-dd"),

            }
        )
        #feature = feature.remove("geo")
        #feature = feature.remove("Geo")
        #feature = feature.remove("geometry")   # optional safeguard
        #feature = feature.remove("geom") 

        # ------------------------------
        # Export to BigQuery
        # ------------------------------
        task = ee.batch.Export.table.toBigQuery(
               collection=ee.FeatureCollection([feature]),
               description="climate_export",
               table="climaterisk-ai.climateriskai_dev.climate_indicators",
               writeDisposition="WRITE_APPEND",
               append=True
               )

        task.start()

        return jsonify({"status": "started", "task_id": task.id})
