"""Centralized configuration — reads env vars (local) or Secret Manager (Cloud Run)."""

import os
from dotenv import load_dotenv

load_dotenv()

# --------------------------------------------------------------------------- #
# Football-Data.org
# --------------------------------------------------------------------------- #
FOOTBALL_API_KEY = os.environ["FOOTBALL_API_KEY"]
FOOTBALL_API_BASE_URL = os.getenv("FOOTBALL_API_BASE_URL", "https://api.football-data.org/v4")

# Tracked competitions (Football-Data.org competition codes)
COMPETITIONS = {
    "PL":  "Premier League",
    "PD":  "La Liga",
    "BL1": "Bundesliga",
    "SA":  "Serie A",
    "FL1": "Ligue 1",
    "CL":  "Champions League",
}

# Delay between API calls (free tier: 10 req/min)
API_RATE_LIMIT_SECONDS = 7

# --------------------------------------------------------------------------- #
# GCP
# --------------------------------------------------------------------------- #
GCP_PROJECT_ID = os.environ["GCP_PROJECT_ID"]
GCP_REGION = os.getenv("GCP_REGION", "europe-west1")

# GCS
GCS_RAW_BUCKET = os.environ["GCS_RAW_BUCKET"]

# BigQuery
BQ_DATASET = os.getenv("BQ_DATASET", "football_data")
BQ_LOCATION = os.getenv("BQ_LOCATION", "EU")
