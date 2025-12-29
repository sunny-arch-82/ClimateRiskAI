from google.cloud import bigquery
from flask import jsonify
import os

PROJECT_ID = os.environ["PROJECT_ID"]
DATASET_ID = os.environ["DATASET_ID"]
table_id = f"{PROJECT_ID}.{DATASET_ID}.climate_indicators"

def monitor_climate_risks(request):
    try:
        client = bigquery.Client()

        sql = f"""
        SELECT
            AVG(overall_risk_score) AS avg_risk,
            COUNT(*) AS rows
        FROM `{PROJECT_ID}.{DATASET_ID}.risk_assessments`
        WHERE assessment_date > TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 7 DAY)
        """

        result = client.query(sql).to_dataframe()

        return jsonify({
            "avg_risk": float(result["avg_risk"][0]) if result["avg_risk"][0] else None,
            "rows": int(result["rows"][0])
        })

    except Exception as e:
        return jsonify({"error": str(e)}), 500
