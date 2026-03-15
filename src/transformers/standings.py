"""Transform raw Football-Data.org standings payload into BigQuery-ready rows."""

from datetime import datetime, timezone


def transform_standings(raw: dict, competition_code: str) -> list[dict]:
    """Flatten the standings table from the API response.

    Handles both league-style (single table) and cup-style (multiple groups).
    Each returned dict maps to a row in `fact_standings`.
    """
    rows = []
    loaded_at = datetime.now(timezone.utc).isoformat()
    season = raw.get("season", {})

    for standing in raw.get("standings", []):
        table_type = standing.get("type", "TOTAL")
        group = standing.get("group")
        stage = standing.get("stage")

        for entry in standing.get("table", []):
            team = entry.get("team", {})
            rows.append({
                "competition_code":  competition_code,
                "competition_name":  raw.get("competition", {}).get("name"),
                "season_id":         season.get("id"),
                "season_start_date": season.get("startDate"),
                "season_end_date":   season.get("endDate"),
                "table_type":        table_type,
                "stage":             stage,
                "group":             group,
                "position":          entry.get("position"),
                "team_id":           team.get("id"),
                "team_name":         team.get("name"),
                "team_short_name":   team.get("shortName"),
                "team_tla":          team.get("tla"),
                "played_games":      entry.get("playedGames"),
                "form":              entry.get("form"),
                "won":               entry.get("won"),
                "draw":              entry.get("draw"),
                "lost":              entry.get("lost"),
                "points":            entry.get("points"),
                "goals_for":         entry.get("goalsFor"),
                "goals_against":     entry.get("goalsAgainst"),
                "goal_difference":   entry.get("goalDifference"),
                "loaded_at":         loaded_at,
            })

    return rows
