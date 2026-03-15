#!/usr/bin/env bash
# setup.sh — one-time GCP project bootstrap
# Run this BEFORE terraform init/apply.
# Usage: ./scripts/setup.sh <project_id> <region>

set -euo pipefail

PROJECT_ID="${1:?Usage: $0 <project_id> <region>}"
REGION="${2:-europe-west1}"
TF_STATE_BUCKET="${PROJECT_ID}-tfstate"

echo "==> Setting active project: ${PROJECT_ID}"
gcloud config set project "${PROJECT_ID}"

echo "==> Enabling base APIs needed for bootstrapping..."
gcloud services enable cloudresourcemanager.googleapis.com \
                        iam.googleapis.com \
                        storage.googleapis.com

echo "==> Creating Terraform state bucket: gs://${TF_STATE_BUCKET}"
if ! gcloud storage buckets describe "gs://${TF_STATE_BUCKET}" &>/dev/null; then
  gcloud storage buckets create "gs://${TF_STATE_BUCKET}" \
    --project="${PROJECT_ID}" \
    --location="${REGION}" \
    --uniform-bucket-level-access
  gcloud storage buckets update "gs://${TF_STATE_BUCKET}" --versioning
  echo "    Bucket created and versioning enabled."
else
  echo "    Bucket already exists, skipping."
fi

echo "==> Initializing Terraform..."
cd "$(dirname "$0")/../terraform"
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"

echo ""
echo "Setup complete!"
echo "Next steps:"
echo "  1. Copy terraform/terraform.tfvars.example → terraform/terraform.tfvars"
echo "  2. Fill in your values (project_id, football_api_key, etc.)"
echo "  3. Run: terraform plan"
echo "  4. Run: terraform apply"
echo "  5. Run: ./scripts/deploy.sh ${PROJECT_ID} ${REGION}"
