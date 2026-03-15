variable "project_id" { type = string }
variable "region"     { type = string }
variable "sa_email"   { type = string }

resource "google_storage_bucket" "raw" {
  project                     = var.project_id
  name                        = "football-raw-${var.project_id}"
  location                    = var.region
  uniform_bucket_level_access = true
  force_destroy               = false

  # Auto-delete raw JSON files after 90 days to control storage costs
  lifecycle_rule {
    condition { age = 90 }
    action    { type = "Delete" }
  }

  versioning {
    enabled = false
  }
}

output "bucket_name" {
  value = google_storage_bucket.raw.name
}
