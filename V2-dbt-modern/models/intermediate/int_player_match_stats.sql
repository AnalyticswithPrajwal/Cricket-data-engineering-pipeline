{{ config(materialized='view') }}

select
    match_id,
    batter as player_name,
    batting_team,

    sum(batter_runs) as runs_scored,

    sum(
        case when wides = 0 then 1 else 0 end
    ) as balls_faced,

    sum(
        case when batter_runs = 4 then 1 else 0 end
    ) as fours,

    sum(
        case when batter_runs = 6 then 1 else 0 end
    ) as sixes,

    round(
        sum(batter_runs) * 100.0 /
        nullif(sum(case when wides = 0 then 1 else 0 end), 0),
        2
    ) as strike_rate

from {{ ref('stg_deliveries') }}

group by
    match_id,
    batter,
    batting_team