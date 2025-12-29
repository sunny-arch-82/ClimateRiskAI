# Implementing Climate Risk Assessment with Earth Engine and BigQuery

## Problem
Organizations face increasing climate-related risks including extreme weather events, sea level rise, and drought conditions that can severely impact infrastructure, supply chains, and business operations. Traditional climate risk assessment methods rely on limited historical data and manual analysis processes that are time-consuming, expensive, and often lack the spatial and temporal resolution needed for accurate risk modeling. Without comprehensive climate risk insights, businesses struggle to make informed decisions about asset placement, insurance strategies, and adaptation planning.

## Solution
This solution creates an automated climate risk assessment system that leverages Google Earth Engine's massive satellite imagery catalog and BigQuery's geospatial analytics capabilities to analyze historical climate patterns and predict future risks. The system processes decades of satellite data to identify trends in temperature, precipitation, vegetation health, and extreme weather events, then uses BigQuery's machine learning capabilities to generate risk scores and actionable insights for climate adaptation planning.

## Architecture Diagram
![Alt text](arch_diag.png)

## Prerequisites
- Google Cloud CLI (gcloud) v400.0.0 or later installed and configured
- Google Cloud project with billing enabled
- Earth Engine account registration (free at https://earthengine.google.com)
- Appropriate permissions for:
  - Earth Engine API access
  - BigQuery dataset and table creation
  - Cloud Functions deployment
  - Cloud Storage bucket creation
  - Cloud Monitoring metrics creation
  - IAM role management

### Google Cloud Login
```
gcloud auth application-default login
```

### Terraform Variables

Configure the deployment through `terraform.tfvars`:

```hcl
# Required variables
project_id = "your-project-id"
region     = "us-central1"

# Optional customization
resource_suffix = "dev"
dataset_location = "US"
function_memory = 2048
function_timeout = 540

# Climate analysis parameters
climate_bounds = [-125, 25, -66, 49]
start_date = "2020-01-01"
end_date = "2023-12-31"

# Monitoring configuration
high_risk_threshold = 25.0
notification_email = "alerts@your-domain.com"
```

### Using Terraform

```bash
# Navigate to terraform directory
cd terraform/

# Initialize Terraform
terraform init

# Review planned changes
terraform plan

# Deploy infrastructure
terraform apply

# Confirm deployment
terraform show
```

### Google Cloud Deployment

```
gcloud functions deploy $FUNCTION_NAME \
  --gen2 \
  --region=$REGION \
  --project=$PROJECT_ID \
  --runtime=python311 \
  --source=$FUNCTION_SOURCE \
  --entry-point=$ENTRY_POINT \
  --memory=2Gi \
  --timeout=540s \
  --service-account=$SERVICE_ACCOUNT \
  --set-env-vars=PROJECT_ID=$PROJECT_ID,DATASET_ID=$DATASET_ID,DEFAULT_START_DATE=$START_DATE,DEFAULT_END_DATE=$END_DATE \
  --trigger-http \
  --allow-unauthenticated
```

| Variable               | Description                                     |
| ---------------------- | ----------------------------------------------- |
| **`$FUNCTION_NAME`**   | Cloud Function name (e.g., `climateriskai_dev`) |
| **`$REGION`**          | GCP region for deployment (e.g., `us-central1`) |
| **`$PROJECT_ID`**      | Google Cloud project ID                         |
| **`$FUNCTION_SOURCE`** | Directory containing the function code          |
| **`$ENTRY_POINT`**     | Python function to execute (entry point)        |
| **`$SERVICE_ACCOUNT`** | Service account used by the function            |
| **`$DATASET_ID`**      | BigQuery dataset name                           |
| **`$START_DATE`**      | Default climate start date                      |
| **`$END_DATE`**        | Default climate end date                        |


### Triggering the Function
```
curl -X POST "$FUNCTION_URL" \
  -H "Content-Type: application/json" \
  -d '{
        "region_bounds": [
          $WEST_LONG,
          $SOUTH_LAT,
          $EAST_LONG,
          $NORTH_LAT
        ]
      }'
```

| Variable            | Description                                  |
| ------------------- | -------------------------------------------- |
| **`$FUNCTION_URL`** | Public HTTPS endpoint of your Cloud Function |
| **`$WEST_LONG`**    | Western longitude bound                      |
| **`$SOUTH_LAT`**    | Southern latitude bound                      |
| **`$EAST_LONG`**    | Eastern longitude bound                      |
| **`$NORTH_LAT`**    | Northern latitude bound                      |

### Output Risk Assessment in Streamlit Web Dashboard
![Alt text](climateriskai_out.png)

