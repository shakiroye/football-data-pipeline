output "pipeline_sa_email" {
  description = "Service account email used by the pipeline"
  value       = module.iam.pipeline_sa_email
}

output "gcs_raw_bucket" {
  description = "GCS bucket name for raw JSON data"
  value       = module.storage.bucket_name
}

output "cloud_run_url" {
  description = "Cloud Run service URL"
  value       = module.cloud_run.service_url
}

output "artifact_registry_repo" {
  description = "Artifact Registry repository URI"
  value       = module.artifact_registry.repository_uri
}
