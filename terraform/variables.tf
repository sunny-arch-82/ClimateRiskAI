# Project Configuration
variable "project_id" {
  description = "The Google Cloud project ID where resources will be created"
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "Project ID must be 6-30 characters, start with a lowercase letter, and contain only lowercase letters, numbers, and hyphens."
  }
}

variable "region" {
  description = "The default region for regional resources"
  type        = string
  default     = "us-central1"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]+[a-z0-9]$", var.region))
    error_message = "Region must be a valid Google Cloud region identifier."
  }
}

variable "project_name" {
  description = "Base name used for resource naming (e.g., 'climate-risk')"
  type        = string
  default     = "climate-risk"
}

variable "environment" {
  description = "Environment identifier (e.g., 'dev', 'prod')"
  type        = string
  default     = "dev"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.environment))
    error_message = "Environment must start with a lowercase letter and contain only lowercase letters, numbers, and hyphens."
  }
}

# Storage Configuration
variable "storage_class" {
  description = "The storage class of the Cloud Storage bucket"
  type        = string
  default     = "STANDARD"
  validation {
    condition = contains([
      "STANDARD",
      "NEARLINE",
      "COLDLINE",
      "ARCHIVE"
    ], var.storage_class)
    error_message = "Storage class must be one of: STANDARD, NEARLINE, COLDLINE, ARCHIVE."
  }
}

variable "bucket_versioning_enabled" {
  description = "Whether to enable object versioning on the bucket"
  type        = bool
  default     = true
}

variable "bucket_lifecycle_age_days" {
  description = "Delete objects older than this many days. Set to 0 to disable lifecycle deletion."
  type        = number
  default     = 30
}

variable "bucket_public_access_prevention" {
  description = "Public access prevention for the bucket"
  type        = string
  default     = "enforced"
  validation {
    condition     = var.bucket_public_access_prevention == "enforced" || var.bucket_public_access_prevention == "unspecified"
    error_message = "bucket_public_access_prevention must be 'enforced' or 'unspecified'."
  }
}

variable "enable_uniform_bucket_level_access" {
  description = "Whether to enable uniform bucket-level access"
  type        = bool
  default     = true
}

# BigQuery Configuration
variable "dataset_location" {
  description = "Location for the BigQuery dataset (e.g., 'US', 'EU')"
  type        = string
  default     = "US"
}

variable "dataset_description" {
  description = "Description for the BigQuery dataset"
  type        = string
  default     = "Climate risk assessment dataset for satellite and climate data."
}

variable "dataset_delete_contents_on_destroy" {
  description = "Whether to delete contents of the BigQuery dataset when destroying"
  type        = bool
  default     = false
}

variable "table_expiration_days" {
  description = "Number of days after which tables in the dataset expire. Set to null for no expiration."
  type        = number
  default     = null
}

# Cloud Functions Configuration
variable "function_runtime" {
  description = "Runtime for Cloud Functions"
  type        = string
  default     = "python311"
}

variable "function_memory_mb" {
  description = "Memory (in MB) allocated to Cloud Functions"
  type        = number
  default     = 2048
}

variable "function_timeout_seconds" {
  description = "Timeout (in seconds) for Cloud Functions"
  type        = number
  default     = 540
}

variable "function_max_instances" {
  description = "Maximum number of instances for Cloud Functions"
  type        = number
  default     = 5
}

variable "default_analysis_start_date" {
  description = "Default start date for climate analysis (YYYY-MM-DD)"
  type        = string
  default     = "2020-01-01"
}

variable "default_analysis_end_date" {
  description = "Default end date for climate analysis (YYYY-MM-DD)"
  type        = string
  default     = "2023-12-31"
}

# Monitoring and Alerting
variable "enable_monitoring_alerts" {
  description = "Whether to enable monitoring alert policies"
  type        = bool
  default     = true
}

variable "notification_channels" {
  description = "List of Monitoring notification channel IDs to use for alerts"
  type        = list(string)
  default     = []
}

# APIs to enable
variable "enable_apis" {
  description = "List of Google Cloud APIs to enable"
  type        = list(string)
  default = [
    "storage.googleapis.com",
    "bigquery.googleapis.com",
    "cloudfunctions.googleapis.com",
    "earthengine.googleapis.com",
    "cloudbuild.googleapis.com",
    "monitoring.googleapis.com",
    "logging.googleapis.com"
  ]
}

# Labels
variable "labels" {
  description = "Additional labels to apply to resources"
  type        = map(string)
  default     = {}
}

variable "zone" {
  description = "Default compute zone"
  type        = string
  default     = "us-central1-a"
}
