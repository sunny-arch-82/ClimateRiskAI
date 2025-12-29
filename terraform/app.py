import streamlit as st
import pandas as pd
from google.cloud import bigquery
import pydeck as pdk
from geopy.distance import geodesic

# --------------------------------------------------------------------
# CONFIG
# --------------------------------------------------------------------
PROJECT_ID = "climaterisk-ai"
DATASET_ID = "climateriskai_dev"
TABLE_NAME = "climate_risk_analysis"

MIN_DISTANCE_KM = 20        # HARD-CODED FILTER DISTANCE
SAMPLE_SIZE = 8000          # SAMPLE BEFORE STRICT FILTER (to avoid O(n²) explosion)

st.set_page_config(page_title="Climate Risk Map", layout="wide")
st.title("🌍 Climate RiskAI — Clean Spaced Risk Map")

client = bigquery.Client(project=PROJECT_ID)

# --------------------------------------------------------------------
# 1. LOAD FROM BIGQUERY
# --------------------------------------------------------------------
st.header("📥 Loading data from BigQuery...")

query = f"""
SELECT location, risk_category
FROM `{PROJECT_ID}.{DATASET_ID}.{TABLE_NAME}`
"""

df = client.query(query).to_dataframe()
st.success(f"Loaded {len(df):,} rows from BigQuery")

# --------------------------------------------------------------------
# 2. PARSE GEOGRAPHY POINT → LON/LAT
# --------------------------------------------------------------------
def parse_geo(point):
    """Convert GEOGRAPHY POINT(lon lat) to numeric lon, lat."""
    p = point.replace("POINT(", "").replace(")", "")
    lon, lat = p.split()
    return float(lon), float(lat)

coords = df["location"].apply(parse_geo)
df["lon"] = coords.apply(lambda x: x[0])
df["lat"] = coords.apply(lambda x: x[1])

# --------------------------------------------------------------------
# 3. STRICT DISTANCE FILTER (ZERO OVERLAP)
# --------------------------------------------------------------------
def strict_distance_filter(df, min_km):
    """
    FULL strict filtering: compares each point to ALL previously kept points.
    Guarantees all points are ≥ min_km apart.
    """
    kept = []
    
    for _, row in df.iterrows():
        current = (row.lat, row.lon)
        too_close = False
        
        for kept_row in kept:
            d = geodesic(current, (kept_row.lat, kept_row.lon)).km
            if d < min_km:
                too_close = True
                break
        
        if not too_close:
            kept.append(row)

    return pd.DataFrame(kept)

# --------------------------------------------------------------------
# 4. SAMPLE + FILTER (Realistic Performance)
# --------------------------------------------------------------------
st.header("Displaying Risk Factor")

df_sampled = df.sample(SAMPLE_SIZE, random_state=42)
df_thinned = strict_distance_filter(df_sampled, MIN_DISTANCE_KM)

#st.success(
#    f"Reduced {len(df):,} → {len(df_thinned):,} cleanly spaced points "
#    f"(min {MIN_DISTANCE_KM} km apart)"
#)

# --------------------------------------------------------------------
# 5. ADD COLORS BY RISK CATEGORY
# --------------------------------------------------------------------
color_map = {
    "LOW": [0, 200, 0],       # Green
    "MEDIUM": [255, 165, 0],  # Orange
    "HIGH": [255, 0, 0],      # Red
}

df_thinned["color"] = df_thinned["risk_category"].map(color_map)

# --------------------------------------------------------------------
# 6. LEGEND
# --------------------------------------------------------------------
st.header("🟦 Risk Level Legend")

st.markdown("""
<div style="display:flex; gap:30px; padding-top:10px;">
    <div style="display:flex; align-items:center;">
        <div style="width:18px; height:18px; background:rgb(0,200,0); margin-right:8px;"></div>
        <b>LOW Risk</b>
    </div>
    <div style="display:flex; align-items:center;">
        <div style="width:18px; height:18px; background:rgb(255,165,0); margin-right:8px;"></div>
        <b>MEDIUM Risk</b>
    </div>
    <div style="display:flex; align-items:center;">
        <div style="width:18px; height:18px; background:rgb(255,0,0); margin-right:8px;"></div>
        <b>HIGH Risk</b>
    </div>
</div>
""", unsafe_allow_html=True)

# --------------------------------------------------------------------
# 7. PYDECK MAP
# --------------------------------------------------------------------
#st.header("🗺️ Interactive Risk Map (No Overlapping Points)")

layer = pdk.Layer(
    "ScatterplotLayer",
    data=df_thinned,
    get_position='[lon, lat]',
    get_color='color',
    get_radius=900,   # Larger radius because points are sparse
    pickable=True
)

view_state = pdk.ViewState(
    latitude=df_thinned["lat"].mean(),
    longitude=df_thinned["lon"].mean(),
    zoom=6
)

risk_map = pdk.Deck(
    layers=[layer],
    initial_view_state=view_state,
    tooltip={"text": "Risk: {risk_category}\nLat: {lat}\nLon: {lon}"}
)

st.pydeck_chart(risk_map)

# --------------------------------------------------------------------
# 8. DATA PREVIEW + METRICS
# --------------------------------------------------------------------
st.header("📋 Preview of Points queried from risk assessment table")
st.dataframe(df_thinned.head(20))

#st.header("📊 Remaining Points")
#st.metric("Total non-overlapping points", f"{len(df_thinned):,}")

