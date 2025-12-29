import ee
import os
from datetime import datetime
from flask import jsonify

# Initialize Earth Engine
EE_PROJECT = os.environ["PROJECT_ID"]
DATASET_ID = os.environ["DATASET_ID"]
print("LOADED NEW VERSION v3")

try:
    ee.Initialize(project=EE_PROJECT)
except Exception as e:
    raise RuntimeError(f"Failed to initialize Earth Engine: {e}")


def process_climate_data(request):
    try:
        req = request.get_json(silent=True) or {}
        region_bounds = req.get("region_bounds", [-104, 37, -94, 41])
        start_date = req.get("start_date", os.environ["DEFAULT_START_DATE"])
        end_date = req.get("end_date", os.environ["DEFAULT_END_DATE"])

        # Convert region bounds to an Earth Engine geometry
        region = ee.Geometry.Rectangle(region_bounds)

        # Load MODIS LST dataset
        collection = (
            ee.ImageCollection("MODIS/061/MOD11A1")
            .filterDate(start_date, end_date)
            .filterBounds(region)
        )

        # DAY & NIGHT temperature extraction
        temp_day = collection.select("LST_Day_1km").mean().multiply(0.02).subtract(273.15)
        temp_night = collection.select("LST_Night_1km").mean().multiply(0.02).subtract(273.15)

        # Build Feature
        feature = ee.Feature(None, {
            "avg_day_temp_c": temp_day.reduceRegion(
                reducer=ee.Reducer.mean(), geometry=region, scale=1000
            ).get("LST_Day_1km"),

            "avg_night_temp_c": temp_night.reduceRegion(
                reducer=ee.Reducer.mean(), geometry=region, scale=1000
            ).get("LST_Night_1km"),

            "analysis_date": datetime.utcnow().isoformat(),
            "analysis_period_start": start_date,
            "analysis_period_end": end_date
        })

        # --------------------------------------------
        # FIXED EARTH ENGINE → BIGQUERY EXPORT (WORKS)
        # --------------------------------------------
        task = ee.batch.Export.table.toBigQuery(
            collection=ee.FeatureCollection([feature]),
            projectId=EE_PROJECT,
            datasetId=DATASET_ID,
            tableId="climate_indicators",
            writeDisposition="WRITE_APPEND"
        )

        task.start()

        return jsonify({"status": "started", "task": str(task.id)})

    except Exception as e:
        return jsonify({"error": str(e)}), 500
