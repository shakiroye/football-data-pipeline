variable "project_id" { type = string }
variable "region"     { type = string }
variable "sa_email"   { type = string }

resource "google_artifact_registry_repository" "pipeline" {
  project       = var.project_id
  location      = var.region
  repository_id = "football-pipeline"
  format        = "DOCKER"
  description   = "Docker images for the Football Data Pipeline"
}

# Allow the pipeline SA to pull images (needed by Cloud Run)
resource "google_artifact_registry_repository_iam_member" "reader" {
  project    = var.project_id
  location   = var.region
  repository = google_artifact_registry_repository.pipeline.repository_id
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${var.sa_email}"
}

output "repository_uri" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.pipeline.repository_id}"
}
