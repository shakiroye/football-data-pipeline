variable "project_id"  { type = string }
variable "bq_location" { type = string }
variable "sa_email"    { type = string }

resource "google_bigquery_dataset" "football" {
  project     = var.project_id
  dataset_id  = "football_data"
  description = "Football Data Pipeline — analytical tables"
  location    = var.bq_location
}

# ------------------------------------------------------------------ #
# fact_matches — one row per match
# ------------------------------------------------------------------ #
resource "google_bigquery_table" "fact_matches" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.football.dataset_id
  table_id   = "fact_matches"

  schema = file("${path.module}/../../../schemas/matches.json")

  time_partitioning {
    type  = "DAY"
    field = "match_date"
  }

  deletion_protection = false
}

# ------------------------------------------------------------------ #
# fact_standings — latest standings snapshot per competition/run
# ------------------------------------------------------------------ #
resource "google_bigquery_table" "fact_standings" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.football.dataset_id
  table_id   = "fact_standings"

  schema = file("${path.module}/../../../schemas/standings.json")

  time_partitioning {
    type  = "DAY"
    field = "loaded_at"
  }

  deletion_protection = false
}

# ------------------------------------------------------------------ #
# raw_scorers — top scorers loaded each run
# ------------------------------------------------------------------ #
resource "google_bigquery_table" "raw_scorers" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.football.dataset_id
  table_id   = "raw_scorers"

  schema = file("${path.module}/../../../schemas/scorers.json")

  time_partitioning {
    type  = "DAY"
    field = "loaded_at"
  }

  deletion_protection = false
}
