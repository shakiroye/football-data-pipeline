variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region for all resources"
  type        = string
  default     = "europe-west1"
}

variable "bq_location" {
  description = "BigQuery dataset location"
  type        = string
  default     = "EU"
}

variable "football_api_key" {
  description = "Football-Data.org API key (stored in Secret Manager)"
  type        = string
  sensitive   = true
}

variable "pipeline_image" {
  description = "Full Docker image URI for the Cloud Run service (set after first build)"
  type        = string
  default     = ""
}
