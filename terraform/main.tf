###########################################################
# 0. RANDOM SUFFIX FOR UNIQUE NAMES
###########################################################
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

###########################################################
# 1. LOCALS
###########################################################
locals {
  # BigQuery dataset ID (no hyphens allowed)
  dataset_id = "climateriskai_dev"

  # Unique suffix for buckets / functions
  resource_suffix = random_string.suffix.result

  bucket_name = "${var.project_name}-data-${var.environment}-${local.resource_suffix}"

  climate_processor_name = "${var.project_name}-processor-${var.environment}-${local.resource_suffix}"
  climate_monitor_name   = "${var.project_name}-monitor-${var.environment}-${local.resource_suffix}"

  common_labels = merge(var.labels, {
    managed_by = "terraform"
    project    = var.project_name
    env        = var.environment
  })
}

###########################################################
# 2. ENABLE REQUIRED GOOGLE CLOUD APIS
###########################################################
resource "google_project_service" "apis" {
  for_each = toset(var.enable_apis)

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

###########################################################
# 3. SERVICE ACCOUNT FOR CLOUD FUNCTIONS
###########################################################
resource "google_service_account" "climate_functions_sa" {
  account_id   = "${var.project_name}-functions-sa"
  display_name = "Climate Risk Assessment Functions Service Account"
  description  = "Service account for climate data processing and monitoring functions"
  project      = var.project_id

  depends_on = [google_project_service.apis]
}

# IAM bindings
resource "google_project_iam_member" "climate_functions_bigquery_admin" {
  project = var.project_id
  role    = "roles/bigquery.admin"
  member  = "serviceAccount:${google_service_account.climate_functions_sa.email}"
}

resource "google_project_iam_member" "climate_functions_storage_admin" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${google_service_account.climate_functions_sa.email}"
}

resource "google_project_iam_member" "climate_functions_earth_engine" {
  project = var.project_id
  role    = "roles/earthengine.viewer"
  member  = "serviceAccount:${google_service_account.climate_functions_sa.email}"
}

resource "google_project_iam_member" "climate_functions_monitoring_writer" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.climate_functions_sa.email}"
}

resource "google_project_iam_member" "climate_functions_logging_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.climate_functions_sa.email}"
}

###########################################################
# 4. CLOUD STORAGE BUCKET FOR DATA + FUNCTION CODE
###########################################################
resource "google_storage_bucket" "climate_data" {
  name          = local.bucket_name
  location      = var.region
  storage_class = var.storage_class
  project       = var.project_id

  versioning {
    enabled = var.bucket_versioning_enabled
  }

  uniform_bucket_level_access = var.enable_uniform_bucket_level_access
  public_access_prevention    = var.bucket_public_access_prevention

  dynamic "lifecycle_rule" {
    for_each = var.bucket_lifecycle_age_days > 0 ? [1] : []
    content {
      condition {
        age = var.bucket_lifecycle_age_days
      }
      action {
        type = "Delete"
      }
    }
  }

  labels = local.common_labels

  depends_on = [google_project_service.apis]
}

###########################################################
# 5. BIGQUERY DATASET
###########################################################
resource "google_bigquery_dataset" "climate_dataset" {
  dataset_id    = local.dataset_id
  friendly_name = "Climate Risk Assessment Dataset"
  description   = var.dataset_description
  location      = var.dataset_location
  project       = var.project_id

  access {
    role          = "OWNER"
    user_by_email = google_service_account.climate_functions_sa.email
  }

  access {
    role          = "READER"
    special_group = "projectReaders"
  }

  access {
    role          = "WRITER"
    special_group = "projectWriters"
  }

  labels = local.common_labels

  delete_contents_on_destroy = var.dataset_delete_contents_on_destroy

  depends_on = [google_project_service.apis]
}

###########################################################
# 6. BIGQUERY TABLE – climate_indicators
###########################################################
resource "google_bigquery_table" "climate_indicators" {
  dataset_id = google_bigquery_dataset.climate_dataset.dataset_id
  table_id   = "climate_indicators"
  project    = var.project_id

  description = "Raw climate indicator data from Earth Engine processing"

  schema = jsonencode([
    {
      name        = "longitude"
      type        = "FLOAT"
      mode        = "REQUIRED"
      description = "Longitude coordinate of the sample point"
    },
    {
      name        = "latitude"
      type        = "FLOAT"
      mode        = "REQUIRED"
      description = "Latitude coordinate of the sample point"
    },
    {
      name        = "location"
      type        = "GEOGRAPHY"
      mode        = "REQUIRED"
      description = "Geographic point location"
    },
    {
      name        = "avg_day_temp_c"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Average daytime temperature in Celsius"
    },
    {
      name        = "avg_night_temp_c"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Average nighttime temperature in Celsius"
    },
    {
      name        = "total_precipitation_mm"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Total precipitation in millimeters"
    },
    {
      name        = "avg_ndvi"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Average Normalized Difference Vegetation Index"
    },
    {
      name        = "avg_evi"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Average Enhanced Vegetation Index"
    },
    {
      name        = "analysis_date"
      type        = "TIMESTAMP"
      mode        = "REQUIRED"
      description = "Timestamp when the analysis was performed"
    },
    {
      name        = "analysis_period_start"
      type        = "DATE"
      mode        = "REQUIRED"
      description = "Start date of the analysis period"
    },
    {
      name        = "analysis_period_end"
      type        = "DATE"
      mode        = "REQUIRED"
      description = "End date of the analysis period"
    }
  ])

  time_partitioning {
    type  = "DAY"
    field = "analysis_date"
  }

  clustering = ["analysis_period_start", "analysis_period_end"]

  labels = local.common_labels
}

###########################################################
# 7. BIGQUERY TABLE – climate_extremes
###########################################################
resource "google_bigquery_table" "climate_extremes" {
  dataset_id = google_bigquery_dataset.climate_dataset.dataset_id
  table_id   = "climate_extremes"
  project    = var.project_id

  description = "Climate extreme events and risk indicators"

  schema = jsonencode([
    {
      name        = "location"
      type        = "GEOGRAPHY"
      mode        = "REQUIRED"
      description = "Geographic location of the extreme event"
    },
    {
      name        = "region_name"
      type        = "STRING"
      mode        = "NULLABLE"
      description = "Human-readable region name"
    },
    {
      name        = "extreme_heat_days"
      type        = "INTEGER"
      mode        = "NULLABLE"
      description = "Number of extreme heat days"
    },
    {
      name        = "extreme_cold_days"
      type        = "INTEGER"
      mode        = "NULLABLE"
      description = "Number of extreme cold days"
    },
    {
      name        = "drought_severity_index"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Drought severity index (0-1 scale)"
    },
    {
      name        = "flood_risk_score"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Flood risk score (0-100 scale)"
    },
    {
      name        = "temperature_trend_slope"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Temperature trend slope (°C per year)"
    },
    {
      name        = "precipitation_trend_slope"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Precipitation trend slope (mm per year)"
    },
    {
      name        = "vegetation_stress_indicator"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Vegetation stress indicator (0-1 scale)"
    },
    {
      name        = "risk_level"
      type        = "STRING"
      mode        = "NULLABLE"
      description = "Risk level classification (LOW, MEDIUM, HIGH)"
    },
    {
      name        = "confidence_score"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Confidence score for the risk assessment (0-1 scale)"
    },
    {
      name        = "last_updated"
      type        = "TIMESTAMP"
      mode        = "REQUIRED"
      description = "Timestamp of last update"
    },
    {
      name        = "data_source"
      type        = "STRING"
      mode        = "NULLABLE"
      description = "Source of the climate data"
    }
  ])

  time_partitioning {
    type  = "DAY"
    field = "last_updated"
  }

  clustering = ["risk_level", "region_name"]

  labels = local.common_labels
}

###########################################################
# 8. BIGQUERY TABLE – risk_assessments
###########################################################
resource "google_bigquery_table" "risk_assessments" {
  dataset_id = google_bigquery_dataset.climate_dataset.dataset_id
  table_id   = "risk_assessments"
  project    = var.project_id

  description = "Comprehensive climate risk assessments and recommendations"

  schema = jsonencode([
    {
      name        = "assessment_id"
      type        = "STRING"
      mode        = "REQUIRED"
      description = "Unique identifier for the assessment"
    },
    {
      name        = "location"
      type        = "GEOGRAPHY"
      mode        = "REQUIRED"
      description = "Geographic location of the assessment"
    },
    {
      name        = "assessment_date"
      type        = "TIMESTAMP"
      mode        = "REQUIRED"
      description = "Date and time of the assessment"
    },
    {
      name        = "overall_risk_score"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Overall risk score (0-100)"
    },
    {
      name        = "heat_risk_component"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Heat risk component score"
    },
    {
      name        = "drought_risk_component"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Drought risk component score"
    },
    {
      name        = "flood_risk_component"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Flood risk component score"
    },
    {
      name        = "ecosystem_risk_component"
      type        = "FLOAT"
      mode        = "NULLABLE"
      description = "Ecosystem risk component score"
    },
    {
      name        = "adaptation_priority"
      type        = "STRING"
      mode        = "NULLABLE"
      description = "Adaptation priority level"
    },
    {
      name        = "recommended_actions"
      type        = "STRING"
      mode        = "REPEATED"
      description = "Array of recommended adaptation actions"
    }
  ])

  time_partitioning {
    type  = "DAY"
    field = "assessment_date"
  }

  clustering = ["adaptation_priority"]

  labels = local.common_labels
}

###########################################################
# 9. BIGQUERY VIEW – climate_risk_analysis
###########################################################
resource "google_bigquery_table" "climate_risk_analysis_view" {
  dataset_id = google_bigquery_dataset.climate_dataset.dataset_id
  table_id   = "climate_risk_analysis"
  project    = var.project_id

  description = "Analytical view for climate risk assessment"

  view {
    query          = <<-EOT
      SELECT
        location,
        avg_day_temp_c AS mean_temp,
        avg_night_temp_c AS mean_night_temp,
        total_precipitation_mm AS total_precip,
        avg_ndvi AS mean_vegetation_health,
        analysis_date,
        analysis_period_start,
        analysis_period_end,
        CASE
          WHEN avg_day_temp_c > 35 THEN 'HIGH'
          WHEN avg_day_temp_c > 30 THEN 'MEDIUM'
          ELSE 'LOW'
        END AS risk_category
      FROM `${var.project_id}.${google_bigquery_dataset.climate_dataset.dataset_id}.climate_indicators`
    EOT
    use_legacy_sql = false
  }

  labels = local.common_labels

  depends_on = [google_bigquery_table.climate_indicators]
}

###########################################################
# 10. BIGQUERY VIEW – risk_dashboard_summary
###########################################################
resource "google_bigquery_table" "risk_dashboard_summary_view" {
  dataset_id = google_bigquery_dataset.climate_dataset.dataset_id
  table_id   = "risk_dashboard_summary"
  project    = var.project_id

  description = "Summary view for climate risk dashboards"

  view {
    query          = <<-EOT
      WITH by_category AS (
        SELECT
          risk_category,
          COUNT(*) AS location_count,
          AVG(mean_temp) AS avg_temp,
          AVG(total_precip) AS avg_precip
        FROM `${var.project_id}.${google_bigquery_dataset.climate_dataset.dataset_id}.climate_risk_analysis`
        GROUP BY risk_category
      )
      SELECT
        risk_category,
        location_count,
        avg_temp,
        avg_precip
      FROM by_category
    EOT
    use_legacy_sql = false
  }

  labels = local.common_labels

  depends_on = [google_bigquery_table.climate_risk_analysis_view]
}

###########################################################
# 11. PACKAGE CLOUD FUNCTION SOURCE CODE
###########################################################
data "archive_file" "climate_processor_source" {
  type        = "zip"
  output_path = "${path.module}/climate_processor_source.zip"
  source_dir  = "${path.module}/functions/climate_processor"
}

resource "google_storage_bucket_object" "climate_processor_source" {
  bucket = google_storage_bucket.climate_data.name
  name   = "climate_processor_source.zip"
  source = data.archive_file.climate_processor_source.output_path
}

data "archive_file" "climate_monitor_source" {
  type        = "zip"
  output_path = "${path.module}/climate_monitor_source.zip"
  source_dir  = "${path.module}/functions/climate_monitor"
}

resource "google_storage_bucket_object" "climate_monitor_source" {
  bucket = google_storage_bucket.climate_data.name
  name   = "climate_monitor_source.zip"
  source = data.archive_file.climate_monitor_source.output_path
}

###########################################################
# 12. CLOUD FUNCTION – climate_processor
###########################################################
resource "google_cloudfunctions_function" "climate_processor" {
  name        = local.climate_processor_name
  description = "Processes Earth Engine climate data and loads into BigQuery"
  project     = var.project_id
  region      = var.region
  runtime     = var.function_runtime

  entry_point         = "process_climate_data"
  available_memory_mb = var.function_memory_mb
  timeout             = var.function_timeout_seconds
  max_instances       = var.function_max_instances

  source_archive_bucket = google_storage_bucket.climate_data.name
  source_archive_object = google_storage_bucket_object.climate_processor_source.name

  trigger_http          = true
  service_account_email = google_service_account.climate_functions_sa.email

  environment_variables = {
    PROJECT_ID         = var.project_id
    DATASET_ID         = google_bigquery_dataset.climate_dataset.dataset_id
    BUCKET_NAME        = google_storage_bucket.climate_data.name
    REGION             = var.region
    DEFAULT_START_DATE = var.default_analysis_start_date
    DEFAULT_END_DATE   = var.default_analysis_end_date
    EE_PROJECT         = var.project_id
  }

  labels = local.common_labels

  depends_on = [
    google_project_service.apis,
    google_storage_bucket_object.climate_processor_source,
    google_bigquery_dataset.climate_dataset
  ]
}

###########################################################
# 13. CLOUD FUNCTION – climate_monitor
###########################################################
resource "google_cloudfunctions_function" "climate_monitor" {
  name        = local.climate_monitor_name
  description = "Monitors climate risk levels and reads from BigQuery"
  project     = var.project_id
  region      = var.region
  runtime     = var.function_runtime

  entry_point         = "monitor_climate_risks"
  available_memory_mb = 1024
  timeout             = 300
  max_instances       = 5

  source_archive_bucket = google_storage_bucket.climate_data.name
  source_archive_object = google_storage_bucket_object.climate_monitor_source.name

  trigger_http          = true
  service_account_email = google_service_account.climate_functions_sa.email

  environment_variables = {
    PROJECT_ID = var.project_id
    DATASET_ID = google_bigquery_dataset.climate_dataset.dataset_id
    REGION     = var.region
  }

  labels = local.common_labels

  depends_on = [
    google_project_service.apis,
    google_storage_bucket_object.climate_monitor_source,
    google_bigquery_dataset.climate_dataset
  ]
}

###########################################################
# 14. MONITORING ALERT POLICY – high_climate_risk
###########################################################
resource "google_monitoring_alert_policy" "high_climate_risk" {
  count = var.enable_monitoring_alerts ? 1 : 0

  project      = var.project_id
  display_name = "High Climate Risk Alert"
  combiner     = "OR"

  conditions {
    display_name = "High Risk Percentage Threshold"
    condition_threshold {
      # Custom metric assumed to be written with resource.type = "global"
      filter          = "resource.type=\"global\" AND metric.type=\"custom.googleapis.com/climate_risk/high_risk_percentage\""
      comparison      = "COMPARISON_GT"
      threshold_value = 25.0
      duration        = "300s"

      aggregations {
        alignment_period   = "300s"
        per_series_aligner = "ALIGN_MEAN"
      }
    }
  }

  notification_channels = var.notification_channels

  alert_strategy {
    auto_close = "86400s"
  }
}

###########################################################
# 15. MONITORING DASHBOARD
###########################################################
resource "google_monitoring_dashboard" "climate_risk_dashboard" {
  project        = var.project_id
  dashboard_json = file("${path.module}/monitoring/climate_risk_dashboard.json")
}
