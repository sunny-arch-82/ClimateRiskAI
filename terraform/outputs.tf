# Service Account Outputs
output "service_account_email" {
  description = "The email address of the service account used by the Cloud Functions"
  value       = google_service_account.climate_functions_sa.email
}

# Storage Outputs
output "climate_data_bucket_name" {
  description = "The name of the Cloud Storage bucket used for climate data and function source code"
  value       = google_storage_bucket.climate_data.name
}

output "climate_data_bucket_url" {
  description = "The URL of the Cloud Storage bucket in the Google Cloud Console"
  value       = "https://console.cloud.google.com/storage/browser/${google_storage_bucket.climate_data.name}?project=${var.project_id}"
}

# BigQuery Resources
output "bigquery_dataset_id" {
  description = "The BigQuery dataset ID for climate data"
  value       = google_bigquery_dataset.climate_dataset.dataset_id
}

output "bigquery_dataset_location" {
  description = "The BigQuery dataset location"
  value       = google_bigquery_dataset.climate_dataset.location
}

output "bigquery_dataset_url" {
  description = "URL to view the BigQuery dataset in the console"
  value       = "https://console.cloud.google.com/bigquery?project=${var.project_id}&d=${google_bigquery_dataset.climate_dataset.dataset_id}"
}

output "climate_indicators_table_id" {
  description = "The ID of the climate indicators table"
  value       = "${google_bigquery_dataset.climate_dataset.dataset_id}.${google_bigquery_table.climate_indicators.table_id}"
}

output "climate_extremes_table_id" {
  description = "The ID of the climate extremes table"
  value       = "${google_bigquery_dataset.climate_dataset.dataset_id}.${google_bigquery_table.climate_extremes.table_id}"
}

output "risk_assessments_table_id" {
  description = "The ID of the risk assessments table"
  value       = "${google_bigquery_dataset.climate_dataset.dataset_id}.${google_bigquery_table.risk_assessments.table_id}"
}

output "climate_risk_analysis_view_id" {
  description = "The ID of the climate risk analysis view"
  value       = "${google_bigquery_dataset.climate_dataset.dataset_id}.${google_bigquery_table.climate_risk_analysis_view.table_id}"
}

output "risk_dashboard_summary_view_id" {
  description = "The ID of the risk dashboard summary view"
  value       = "${google_bigquery_dataset.climate_dataset.dataset_id}.${google_bigquery_table.risk_dashboard_summary_view.table_id}"
}

# Cloud Functions Outputs
output "climate_processor_function_name" {
  description = "The name of the climate processor Cloud Function"
  value       = google_cloudfunctions_function.climate_processor.name
}

output "climate_processor_function_url" {
  description = "The HTTPS trigger URL for the climate processor function"
  value       = google_cloudfunctions_function.climate_processor.https_trigger_url
}

output "climate_processor_function_region" {
  description = "The region where the climate processor function is deployed"
  value       = google_cloudfunctions_function.climate_processor.region
}

output "climate_processor_function_service_account" {
  description = "The service account used by the climate processor function"
  value       = google_cloudfunctions_function.climate_processor.service_account_email
}

output "climate_processor_function_runtime" {
  description = "The runtime environment of the climate processor function"
  value       = google_cloudfunctions_function.climate_processor.runtime
}

output "climate_processor_function_memory_mb" {
  description = "Memory allocated to the climate processor function (in MB)"
  value       = google_cloudfunctions_function.climate_processor.available_memory_mb
}

output "climate_processor_function_timeout" {
  description = "Timeout of the climate processor function (in seconds)"
  value       = google_cloudfunctions_function.climate_processor.timeout
}

output "climate_monitor_function_name" {
  description = "The name of the climate monitor Cloud Function"
  value       = google_cloudfunctions_function.climate_monitor.name
}

output "climate_monitor_function_url" {
  description = "The HTTPS trigger URL for the climate monitor function"
  value       = google_cloudfunctions_function.climate_monitor.https_trigger_url
}

output "climate_monitor_function_region" {
  description = "The region where the climate monitor function is deployed"
  value       = google_cloudfunctions_function.climate_monitor.region
}

output "climate_monitor_function_runtime" {
  description = "The runtime environment of the climate monitor function"
  value       = google_cloudfunctions_function.climate_monitor.runtime
}

output "climate_monitor_function_memory_mb" {
  description = "Memory allocated to the climate monitor function (in MB)"
  value       = google_cloudfunctions_function.climate_monitor.available_memory_mb
}

output "climate_monitor_function_timeout" {
  description = "Timeout of the climate monitor function (in seconds)"
  value       = google_cloudfunctions_function.climate_monitor.timeout
}
