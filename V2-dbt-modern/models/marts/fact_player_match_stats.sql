{{ config(materialized='table') }}

select
    match_id,
    player_name,
    batting_team,
    runs_scored,
    balls_faced,
    fours,
    sixes,
    strike_rate,

    case
        when runs_scored >= 100 then 'Century'
        when runs_scored >= 50 then 'Half Century'
        else 'Below 50'
    end as batting_performance

from {{ ref('int_player_match_stats') }}