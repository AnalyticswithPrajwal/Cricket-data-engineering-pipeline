-- 1. Top 10 run scorers

SELECT
    player_name,
    SUM(runs_scored) AS total_runs
FROM CRICKET_ANALYTICS.DBT_PROD.FACT_PLAYER_MATCH_STATS
GROUP BY player_name
ORDER BY total_runs DESC
LIMIT 10;

-- 2. Player strike rate

SELECT
    player_name,
    SUM(runs_scored) AS total_runs,
    SUM(balls_faced) AS balls_faced,
    ROUND(
        SUM(runs_scored) * 100.0 /
        NULLIF(SUM(balls_faced), 0),
        2
    ) AS strike_rate
FROM CRICKET_ANALYTICS.DBT_PROD.FACT_PLAYER_MATCH_STATS
GROUP BY player_name
HAVING SUM(balls_faced) > 0
ORDER BY strike_rate DESC
LIMIT 10;

-- 3. Bowler economy rate

SELECT
    bowler,
    SUM(total_runs - byes - leg_byes) AS runs_conceded,
    SUM(
        CASE
            WHEN wides = 0 AND no_balls = 0 THEN 1
            ELSE 0
        END
    ) AS legal_balls,
    ROUND(
        SUM(total_runs - byes - leg_byes) * 6.0 /
        NULLIF(
            SUM(
                CASE
                    WHEN wides = 0 AND no_balls = 0 THEN 1
                    ELSE 0
                END
            ),
            0
        ),
        2
    ) AS economy_rate
FROM CRICKET_ANALYTICS.DBT_PROD.FACT_DELIVERIES
GROUP BY bowler
HAVING legal_balls > 0
ORDER BY economy_rate
LIMIT 10;

-- This query calculates economy using total runs less byes and leg-byes, divided by legal balls. It should be reviewed for any special penalty-run cases in the source data.

-- 4. Team innings performance

SELECT
    batting_team,
    SUM(total_runs) AS total_runs,
    SUM(wickets) AS total_wickets,
    SUM(legal_balls) AS legal_balls,
    ROUND(SUM(legal_balls) / 6.0, 1) AS overs_bowled
FROM CRICKET_ANALYTICS.DBT_PROD.FACT_TEAM_MATCH_STATS
GROUP BY batting_team
ORDER BY total_runs DESC;

-- 5. Win percentage by toss decision

SELECT
    toss_decision,
    COUNT(*) AS matches,
    COUNT_IF(winner = toss_winner) AS toss_winner_wins,
    ROUND(
        COUNT_IF(winner = toss_winner) * 100.0 /
        NULLIF(COUNT_IF(winner IS NOT NULL), 0),
        2
    ) AS toss_winner_win_percentage
FROM CRICKET_ANALYTICS.DBT_PROD.DIM_MATCHES
WHERE toss_decision IS NOT NULL
GROUP BY toss_decision
ORDER BY toss_decision;

-- This calculates the percentage of matches with a recorded winner in which the toss-winning team also won, grouped by the toss decision.
