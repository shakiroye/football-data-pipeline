"""Cloud Run entry point.

Exposes:
  POST /run   — triggered by Cloud Scheduler, runs the full ETL pipeline
  GET  /health — liveness probe
"""

import logging
import traceback
from flask import Flask, jsonify
from src import config
from src.extractors.football_api import FootballAPIClient
from src.loaders import gcs, bigquery as bq
from src.transformers import matches as match_tf
from src.transformers import standings as standings_tf
from src.transformers import scorers as scorers_tf

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s — %(message)s",
)
logger = logging.getLogger(__name__)

app = Flask(__name__)


@app.get("/health")
def health():
    return jsonify({"status": "ok"}), 200


@app.post("/run")
def run_pipeline():
    """Execute the full ETL for all tracked competitions."""
    client = FootballAPIClient()
    results = {}

    for code, name in config.COMPETITIONS.items():
        logger.info(f"{'=' * 50}")
        logger.info(f"Processing competition: {name} ({code})")
        try:
            raw = client.fetch_all(code)

            # 1. Store raw JSON in GCS
            gcs.upload_raw(raw["matches"],   code, "matches")
            gcs.upload_raw(raw["standings"], code, "standings")
            gcs.upload_raw(raw["scorers"],   code, "scorers")

            # 2. Transform
            match_rows    = match_tf.transform_matches(raw["matches"], code)
            standing_rows = standings_tf.transform_standings(raw["standings"], code)
            scorer_rows   = scorers_tf.transform_scorers(raw["scorers"], code)

            # 3. Load into BigQuery
            bq.load_matches(match_rows)
            bq.load_standings(standing_rows)
            bq.load_scorers(scorer_rows)

            results[code] = {
                "status":    "success",
                "matches":   len(match_rows),
                "standings": len(standing_rows),
                "scorers":   len(scorer_rows),
            }
            logger.info(f"[{code}] Done — {results[code]}")

        except Exception as exc:
            logger.error(f"[{code}] Pipeline failed: {exc}\n{traceback.format_exc()}")
            results[code] = {"status": "error", "error": str(exc)}

    all_ok = all(v["status"] == "success" for v in results.values())
    status_code = 200 if all_ok else 207  # 207 Multi-Status if partial failures

    logger.info(f"Pipeline complete. Results: {results}")
    return jsonify({"results": results}), status_code


if __name__ == "__main__":
    # Local development only — use gunicorn in production (see Dockerfile)
    app.run(host="0.0.0.0", port=8080, debug=True)
