terraform {
  required_version = ">= 1.7"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }

  # Remote state in GCS — bucket must exist before running terraform init
  # Create it manually once: gsutil mb -p <project_id> gs://<project_id>-tfstate
  backend "gcs" {
    bucket = "" # filled via -backend-config="bucket=<project_id>-tfstate"
    prefix = "football-pipeline/state"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# --------------------------------------------------------------------------- #
# Modules
# --------------------------------------------------------------------------- #

module "apis" {
  source     = "./modules/apis"
  project_id = var.project_id
}

module "iam" {
  source     = "./modules/iam"
  project_id = var.project_id
  depends_on = [module.apis]
}

module "storage" {
  source     = "./modules/storage"
  project_id = var.project_id
  region     = var.region
  sa_email   = module.iam.pipeline_sa_email
  depends_on = [module.iam]
}

module "bigquery" {
  source      = "./modules/bigquery"
  project_id  = var.project_id
  bq_location = var.bq_location
  sa_email    = module.iam.pipeline_sa_email
  depends_on  = [module.iam]
}

module "artifact_registry" {
  source     = "./modules/artifact_registry"
  project_id = var.project_id
  region     = var.region
  sa_email   = module.iam.pipeline_sa_email
  depends_on = [module.apis]
}

module "cloud_run" {
  source           = "./modules/cloud_run"
  project_id       = var.project_id
  region           = var.region
  sa_email         = module.iam.pipeline_sa_email
  pipeline_image   = var.pipeline_image
  gcs_bucket       = module.storage.bucket_name
  football_api_key = var.football_api_key
  depends_on       = [module.iam, module.storage, module.bigquery, module.artifact_registry]
}

module "scheduler" {
  source          = "./modules/scheduler"
  project_id      = var.project_id
  region          = var.region
  cloud_run_url   = module.cloud_run.service_url
  sa_email        = module.iam.pipeline_sa_email
  depends_on      = [module.cloud_run]
}
