{{ config(materialized='view') }}

select
    match_id,
    innings_number,
    batting_team,

    sum(total_runs) as total_runs,

    sum(batter_runs) as runs_from_bat,

    sum(extra_runs) as total_extras,

    sum(wides) as wides,

    sum(no_balls) as no_balls,

    sum(byes) as byes,

    sum(leg_byes) as leg_byes,

    sum(wicket_count) as wickets,

    count(*) as legal_and_illegal_deliveries,

    sum(
        case when wides = 0 and no_balls = 0 then 1 else 0 end
    ) as legal_balls,

    round(
        sum(total_runs) * 6.0 /
        nullif(sum(case when wides = 0 and no_balls = 0 then 1 else 0 end), 0),
        2
    ) as run_rate

from {{ ref('stg_deliveries') }}

group by
    match_id,
    innings_number,
    batting_team