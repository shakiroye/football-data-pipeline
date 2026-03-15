variable "project_id"       { type = string }
variable "region"           { type = string }
variable "sa_email"         { type = string }
variable "pipeline_image"   { type = string }
variable "gcs_bucket"       { type = string }
variable "football_api_key" {
  type      = string
  sensitive = true
}

# Store the API key securely in Secret Manager
resource "google_secret_manager_secret" "api_key" {
  project   = var.project_id
  secret_id = "football-api-key"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "api_key" {
  secret      = google_secret_manager_secret.api_key.id
  secret_data = var.football_api_key
}

# Cloud Run service
resource "google_cloud_run_v2_service" "pipeline" {
  project  = var.project_id
  name     = "football-pipeline"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = var.sa_email

    # Allow up to 10 minutes for the full pipeline run
    timeout = "600s"

    scaling {
      min_instance_count = 0
      max_instance_count = 1
    }

    containers {
      image = var.pipeline_image == "" ? "gcr.io/cloudrun/placeholder" : var.pipeline_image

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }

      env {
        name  = "GCP_PROJECT_ID"
        value = var.project_id
      }
      env {
        name  = "GCP_REGION"
        value = var.region
      }
      env {
        name  = "GCS_RAW_BUCKET"
        value = var.gcs_bucket
      }
      env {
        name  = "BQ_DATASET"
        value = "football_data"
      }
      env {
        name  = "BQ_LOCATION"
        value = "EU"
      }

      # API key injected from Secret Manager at runtime
      env {
        name = "FOOTBALL_API_KEY"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.api_key.secret_id
            version = "latest"
          }
        }
      }
    }
  }

  lifecycle {
    # Prevent Terraform from overriding the image on every plan
    # (image is updated via Cloud Build deploy step)
    ignore_changes = [template[0].containers[0].image]
  }
}

output "service_url" {
  value = google_cloud_run_v2_service.pipeline.uri
}
