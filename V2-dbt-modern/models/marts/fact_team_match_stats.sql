{{ config(materialized='table') }}

select
    match_id,
    innings_number,
    batting_team,
    total_runs,
    runs_from_bat,
    total_extras,
    wides,
    no_balls,
    byes,
    leg_byes,
    wickets,
    legal_balls,
    round(legal_balls / 6.0, 1) as overs_bowled,
    run_rate

from {{ ref('int_team_match_stats') }}