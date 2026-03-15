"""Load transformed rows into BigQuery using streaming inserts (insertAll)."""

import logging
from google.cloud import bigquery
from src import config

logger = logging.getLogger(__name__)

_client: bigquery.Client | None = None


def _get_client() -> bigquery.Client:
    global _client
    if _client is None:
        _client = bigquery.Client(
            project=config.GCP_PROJECT_ID,
            location=config.BQ_LOCATION,
        )
    return _client


def _table_ref(table_name: str) -> str:
    return f"{config.GCP_PROJECT_ID}.{config.BQ_DATASET}.{table_name}"


def stream_rows(rows: list[dict], table_name: str) -> None:
    """Insert rows into a BigQuery table via the streaming API.

    Skips the call silently when the rows list is empty.
    """
    if not rows:
        logger.info(f"No rows to insert into {table_name}, skipping.")
        return

    client = _get_client()
    table_id = _table_ref(table_name)

    errors = client.insert_rows_json(table_id, rows)
    if errors:
        raise RuntimeError(f"BigQuery streaming errors in {table_name}: {errors}")

    logger.info(f"Inserted {len(rows)} rows into {table_id}")


def load_matches(rows: list[dict]) -> None:
    stream_rows(rows, "fact_matches")


def load_standings(rows: list[dict]) -> None:
    stream_rows(rows, "fact_standings")


def load_scorers(rows: list[dict]) -> None:
    stream_rows(rows, "raw_scorers")
