variable "project_id"    { type = string }
variable "region"        { type = string }
variable "cloud_run_url" { type = string }
variable "sa_email"      { type = string }

# Trigger the pipeline daily at 03:00 UTC
resource "google_cloud_scheduler_job" "daily_pipeline" {
  project  = var.project_id
  region   = var.region
  name     = "football-pipeline-daily"
  schedule = "0 3 * * *"
  time_zone = "UTC"

  http_target {
    uri         = "${var.cloud_run_url}/run"
    http_method = "POST"
    body        = base64encode("{}")
    headers = {
      "Content-Type" = "application/json"
    }

    oidc_token {
      service_account_email = var.sa_email
      audience              = var.cloud_run_url
    }
  }

  retry_config {
    retry_count          = 3
    min_backoff_duration = "5s"
    max_backoff_duration = "3600s"
    max_doublings        = 5
  }
}
