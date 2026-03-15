"""Transform raw Football-Data.org scorers payload into BigQuery-ready rows."""

from datetime import datetime, timezone


def transform_scorers(raw: dict, competition_code: str) -> list[dict]:
    """Flatten the top scorers list from the API response.

    Each returned dict maps to a row in `raw_scorers` (and downstream views).
    """
    rows = []
    loaded_at = datetime.now(timezone.utc).isoformat()
    season = raw.get("season", {})

    for entry in raw.get("scorers", []):
        player = entry.get("player", {})
        team = entry.get("team", {})

        rows.append({
            "competition_code":  competition_code,
            "competition_name":  raw.get("competition", {}).get("name"),
            "season_id":         season.get("id"),
            "season_start_date": season.get("startDate"),
            "season_end_date":   season.get("endDate"),
            "player_id":         player.get("id"),
            "player_name":       player.get("name"),
            "player_first_name": player.get("firstName"),
            "player_last_name":  player.get("lastName"),
            "player_nationality":player.get("nationality"),
            "player_dob":        player.get("dateOfBirth"),
            "player_position":   player.get("position"),
            "team_id":           team.get("id"),
            "team_name":         team.get("name"),
            "goals":             entry.get("goals"),
            "assists":           entry.get("assists"),
            "penalties":         entry.get("penalties"),
            "played_matches":    entry.get("playedMatches"),
            "loaded_at":         loaded_at,
        })

    return rows
