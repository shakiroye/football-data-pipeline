-- View: vw_season_stats
-- Season-level aggregations: total goals, average goals per match,
-- most active matchday, and number of matches played per competition.
-- Useful for cross-competition comparisons on the portfolio dashboard.

CREATE OR REPLACE VIEW `${project_id}.football_data.vw_season_stats` AS

SELECT
  competition_code,
  competition_name,
  season_id,
  season_start_date,
  season_end_date,

  -- Match counts
  COUNT(*)                                    AS total_matches,
  COUNTIF(status = 'FINISHED')               AS finished_matches,
  COUNTIF(status = 'SCHEDULED')              AS scheduled_matches,

  -- Goal stats (finished matches only)
  SUM(CASE WHEN status = 'FINISHED' THEN ft_home_goals + ft_away_goals END)
                                              AS total_goals,
  ROUND(
    SAFE_DIVIDE(
      SUM(CASE WHEN status = 'FINISHED' THEN ft_home_goals + ft_away_goals END),
      COUNTIF(status = 'FINISHED')
    ), 2
  )                                           AS avg_goals_per_match,

  -- Home advantage
  COUNTIF(status = 'FINISHED' AND winner = 'HOME_TEAM')
                                              AS home_wins,
  COUNTIF(status = 'FINISHED' AND winner = 'AWAY_TEAM')
                                              AS away_wins,
  COUNTIF(status = 'FINISHED' AND winner = 'DRAW')
                                              AS draws,

  -- Date range of finished matches
  MIN(CASE WHEN status = 'FINISHED' THEN match_date END) AS first_match_date,
  MAX(CASE WHEN status = 'FINISHED' THEN match_date END) AS last_match_date

FROM `${project_id}.football_data.fact_matches`
GROUP BY 1, 2, 3, 4, 5
ORDER BY competition_code, season_id;
