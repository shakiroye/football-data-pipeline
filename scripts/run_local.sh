#!/usr/bin/env bash
# run_local.sh — run the pipeline locally using Docker
# Requires a .env file at the project root (copy from .env.example).
# Usage: ./scripts/run_local.sh

set -euo pipefail

ROOT="$(dirname "$0")/.."
ENV_FILE="${ROOT}/.env"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "ERROR: .env file not found. Copy .env.example and fill in your values."
  exit 1
fi

echo "==> Building Docker image locally..."
docker build --tag football-pipeline:local "${ROOT}"

echo "==> Running pipeline (POST /run)..."
docker run --rm \
  --env-file "${ENV_FILE}" \
  -p 8080:8080 \
  --name football-pipeline-local \
  football-pipeline:local &

CONTAINER_PID=$!

# Wait for the server to start
sleep 3

echo "==> Calling POST /run ..."
curl -s -X POST http://localhost:8080/run | python3 -m json.tool

echo "==> Stopping container..."
docker stop football-pipeline-local 2>/dev/null || true
wait $CONTAINER_PID 2>/dev/null || true

echo "Done."
