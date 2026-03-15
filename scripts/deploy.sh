#!/usr/bin/env bash
# deploy.sh — build Docker image, push to Artifact Registry, deploy to Cloud Run
# Usage: ./scripts/deploy.sh <project_id> <region>

set -euo pipefail

PROJECT_ID="${1:?Usage: $0 <project_id> <region>}"
REGION="${2:-europe-west1}"
AR_REPO="football-pipeline"
IMAGE_NAME="football-pipeline"
TAG=$(git rev-parse --short HEAD 2>/dev/null || echo "latest")

FULL_IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/${IMAGE_NAME}:${TAG}"

echo "==> Configuring Docker authentication for Artifact Registry..."
gcloud auth configure-docker "${REGION}-docker.pkg.dev" --quiet

echo "==> Building image: ${FULL_IMAGE}"
docker build \
  --tag "${FULL_IMAGE}" \
  --tag "${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/${IMAGE_NAME}:latest" \
  "$(dirname "$0")/.."

echo "==> Pushing image..."
docker push "${FULL_IMAGE}"
docker push "${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/${IMAGE_NAME}:latest"

echo "==> Deploying to Cloud Run..."
gcloud run deploy football-pipeline \
  --image "${FULL_IMAGE}" \
  --region "${REGION}" \
  --platform managed \
  --no-allow-unauthenticated \
  --project "${PROJECT_ID}"

echo ""
echo "Deployment complete! Image: ${FULL_IMAGE}"
echo "Trigger a manual run with:"
echo "  gcloud run jobs execute football-pipeline --region ${REGION}"
echo "Or invoke directly:"
SERVICE_URL=$(gcloud run services describe football-pipeline --region "${REGION}" --format "value(status.url)" --project "${PROJECT_ID}")
echo "  curl -X POST ${SERVICE_URL}/run -H 'Authorization: Bearer \$(gcloud auth print-identity-token)'"
