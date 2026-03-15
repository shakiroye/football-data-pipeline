-- View: vw_team_performance
-- Aggregates wins, draws, losses, goals scored/conceded and points per team
-- across all tracked competitions (finished matches only).
-- Use this as the primary source for the Looker Studio performance dashboard.

CREATE OR REPLACE VIEW `${project_id}.football_data.vw_team_performance` AS

WITH home_stats AS (
  SELECT
    competition_code,
    competition_name,
    season_id,
    home_team_id    AS team_id,
    home_team_name  AS team_name,
    COUNT(*)                                                        AS played,
    COUNTIF(winner = 'HOME_TEAM')                                   AS won,
    COUNTIF(winner = 'DRAW')                                        AS drawn,
    COUNTIF(winner = 'AWAY_TEAM')                                   AS lost,
    SUM(ft_home_goals)                                              AS goals_for,
    SUM(ft_away_goals)                                              AS goals_against,
    SUM(CASE winner WHEN 'HOME_TEAM' THEN 3 WHEN 'DRAW' THEN 1 ELSE 0 END) AS points
  FROM `${project_id}.football_data.fact_matches`
  WHERE status = 'FINISHED'
    AND ft_home_goals IS NOT NULL
  GROUP BY 1, 2, 3, 4, 5
),

away_stats AS (
  SELECT
    competition_code,
    competition_name,
    season_id,
    away_team_id    AS team_id,
    away_team_name  AS team_name,
    COUNT(*)                                                        AS played,
    COUNTIF(winner = 'AWAY_TEAM')                                   AS won,
    COUNTIF(winner = 'DRAW')                                        AS drawn,
    COUNTIF(winner = 'HOME_TEAM')                                   AS lost,
    SUM(ft_away_goals)                                              AS goals_for,
    SUM(ft_home_goals)                                              AS goals_against,
    SUM(CASE winner WHEN 'AWAY_TEAM' THEN 3 WHEN 'DRAW' THEN 1 ELSE 0 END) AS points
  FROM `${project_id}.football_data.fact_matches`
  WHERE status = 'FINISHED'
    AND ft_away_goals IS NOT NULL
  GROUP BY 1, 2, 3, 4, 5
),

combined AS (
  SELECT * FROM home_stats
  UNION ALL
  SELECT * FROM away_stats
)

SELECT
  competition_code,
  competition_name,
  season_id,
  team_id,
  team_name,
  SUM(played)         AS played,
  SUM(won)            AS won,
  SUM(drawn)          AS drawn,
  SUM(lost)           AS lost,
  SUM(goals_for)      AS goals_for,
  SUM(goals_against)  AS goals_against,
  SUM(goals_for) - SUM(goals_against) AS goal_difference,
  SUM(points)         AS points,
  ROUND(SAFE_DIVIDE(SUM(won), SUM(played)) * 100, 1) AS win_pct
FROM combined
GROUP BY 1, 2, 3, 4, 5
ORDER BY competition_code, points DESC;
