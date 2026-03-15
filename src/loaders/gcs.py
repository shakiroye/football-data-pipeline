"""Upload raw JSON payloads to Google Cloud Storage."""

import json
import logging
from datetime import datetime, timezone
from google.cloud import storage
from src import config

logger = logging.getLogger(__name__)

_client: storage.Client | None = None


def _get_client() -> storage.Client:
    global _client
    if _client is None:
        _client = storage.Client(project=config.GCP_PROJECT_ID)
    return _client


def upload_raw(data: dict, competition_code: str, data_type: str) -> str:
    """Upload a raw API payload to GCS.

    Stored at: competitions/{comp_code}/{YYYY-MM-DD}/{data_type}.json

    Returns the full GCS URI (gs://...).
    """
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    blob_name = f"competitions/{competition_code}/{today}/{data_type}.json"

    bucket = _get_client().bucket(config.GCS_RAW_BUCKET)
    blob = bucket.blob(blob_name)
    blob.upload_from_string(
        data=json.dumps(data, ensure_ascii=False, indent=2),
        content_type="application/json",
    )

    uri = f"gs://{config.GCS_RAW_BUCKET}/{blob_name}"
    logger.info(f"Uploaded raw {data_type} for {competition_code} → {uri}")
    return uri
