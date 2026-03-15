variable "project_id" {
  type = string
}

# Dedicated service account — least-privilege principle
resource "google_service_account" "pipeline" {
  project      = var.project_id
  account_id   = "football-pipeline-sa"
  display_name = "Football Pipeline Service Account"
}

locals {
  roles = [
    "roles/storage.objectAdmin",          # read/write GCS
    "roles/bigquery.dataEditor",          # insert rows into BQ
    "roles/bigquery.jobUser",             # run BQ jobs
    "roles/secretmanager.secretAccessor", # read API key secret
    "roles/run.invoker",                  # Cloud Scheduler → Cloud Run
    "roles/logging.logWriter",            # write Cloud Logging
  ]
}

resource "google_project_iam_member" "pipeline_roles" {
  for_each = toset(local.roles)

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.pipeline.email}"
}

output "pipeline_sa_email" {
  value = google_service_account.pipeline.email
}
