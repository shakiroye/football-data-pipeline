"""Transform raw Football-Data.org match payload into BigQuery-ready rows."""

from datetime import datetime, timezone
from typing import Any


def transform_matches(raw: dict, competition_code: str) -> list[dict]:
    """Flatten the matches list from the API response.

    Each returned dict maps directly to a row in `fact_matches`.
    Fields are typed to match the BigQuery schema (see schemas/matches.json).
    """
    rows = []
    loaded_at = datetime.now(timezone.utc).isoformat()

    for match in raw.get("matches", []):
        score = match.get("score", {})
        full_time = score.get("fullTime", {})
        half_time = score.get("halfTime", {})

        home_team = match.get("homeTeam", {})
        away_team = match.get("awayTeam", {})
        competition = match.get("competition", {})
        season = match.get("season", {})
        referees = match.get("referees", [])

        rows.append({
            "match_id":             match.get("id"),
            "competition_code":     competition_code,
            "competition_name":     competition.get("name"),
            "season_id":            season.get("id"),
            "season_start_date":    season.get("startDate"),
            "season_end_date":      season.get("endDate"),
            "match_date":           _parse_date(match.get("utcDate")),
            "utc_date":             match.get("utcDate"),
            "status":               match.get("status"),
            "matchday":             match.get("matchday"),
            "stage":                match.get("stage"),
            "group":                match.get("group"),
            "home_team_id":         home_team.get("id"),
            "home_team_name":       home_team.get("name"),
            "home_team_short_name": home_team.get("shortName"),
            "home_team_tla":        home_team.get("tla"),
            "away_team_id":         away_team.get("id"),
            "away_team_name":       away_team.get("name"),
            "away_team_short_name": away_team.get("shortName"),
            "away_team_tla":        away_team.get("tla"),
            "winner":               score.get("winner"),
            "duration":             score.get("duration"),
            "ft_home_goals":        _int(full_time.get("home")),
            "ft_away_goals":        _int(full_time.get("away")),
            "ht_home_goals":        _int(half_time.get("home")),
            "ht_away_goals":        _int(half_time.get("away")),
            "referee_count":        len(referees),
            "loaded_at":            loaded_at,
        })

    return rows


def _parse_date(utc_str: Any) -> str | None:
    """Extract YYYY-MM-DD from an ISO 8601 datetime string."""
    if not utc_str:
        return None
    return utc_str[:10]


def _int(value: Any) -> int | None:
    if value is None:
        return None
    return int(value)
