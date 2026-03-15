"""Football-Data.org v4 API client with rate limiting and simple retry logic."""

import time
import logging
from typing import Optional
import requests
from src import config

logger = logging.getLogger(__name__)


class FootballAPIClient:
    def __init__(self):
        self.session = requests.Session()
        self.session.headers.update({
            "X-Auth-Token": config.FOOTBALL_API_KEY,
            "Accept": "application/json",
        })
        self.base_url = config.FOOTBALL_API_BASE_URL
        self._last_call_time: float = 0.0

    def _get(self, endpoint: str, params: Optional[dict] = None) -> dict:
        """GET with rate limiting (respects 10 req/min on free tier)."""
        elapsed = time.time() - self._last_call_time
        wait = config.API_RATE_LIMIT_SECONDS - elapsed
        if wait > 0:
            logger.debug(f"Rate limit: waiting {wait:.1f}s before {endpoint}")
            time.sleep(wait)

        url = f"{self.base_url}{endpoint}"
        logger.info(f"GET {url} params={params}")

        for attempt in range(3):
            resp = self.session.get(url, params=params, timeout=30)
            self._last_call_time = time.time()

            if resp.status_code == 200:
                return resp.json()
            if resp.status_code == 429:
                retry_after = int(resp.headers.get("X-RequestCounter-Reset", 60))
                logger.warning(f"429 Rate limited — waiting {retry_after}s (attempt {attempt + 1}/3)")
                time.sleep(retry_after)
                continue
            resp.raise_for_status()

        raise RuntimeError(f"Failed after 3 attempts on {url}")

    # ------------------------------------------------------------------ #
    # API endpoints
    # ------------------------------------------------------------------ #

    def get_matches(self, competition_code: str, season: Optional[int] = None) -> dict:
        """Fetch all matches for a competition (current season by default)."""
        params = {}
        if season:
            params["season"] = season
        return self._get(f"/competitions/{competition_code}/matches", params=params)

    def get_standings(self, competition_code: str, season: Optional[int] = None) -> dict:
        """Fetch standings for a competition."""
        params = {}
        if season:
            params["season"] = season
        return self._get(f"/competitions/{competition_code}/standings", params=params)

    def get_scorers(self, competition_code: str, season: Optional[int] = None, limit: int = 20) -> dict:
        """Fetch top scorers for a competition."""
        params = {"limit": limit}
        if season:
            params["season"] = season
        return self._get(f"/competitions/{competition_code}/scorers", params=params)

    def fetch_all(self, competition_code: str) -> dict:
        """Fetch matches + standings + scorers for a single competition."""
        logger.info(f"[{competition_code}] Starting extraction...")
        return {
            "matches":   self.get_matches(competition_code),
            "standings": self.get_standings(competition_code),
            "scorers":   self.get_scorers(competition_code),
        }
