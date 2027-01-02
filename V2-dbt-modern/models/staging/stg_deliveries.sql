{{ config(materialized='view') }}

select
    r.filename as match_id,
    inn.index + 1 as innings_number,
    inn.value:team::varchar as batting_team,
    ov.value:over::integer + 1 as over_number,
    del.index + 1 as delivery_number,

    del.value:batter::varchar as batter,
    del.value:bowler::varchar as bowler,
    del.value:non_striker::varchar as non_striker,

    del.value:runs:batter::integer as batter_runs,
    del.value:runs:extras::integer as extra_runs,
    del.value:runs:total::integer as total_runs,

    coalesce(del.value:extras:wides::integer, 0) as wides,
    coalesce(del.value:extras:noballs::integer, 0) as no_balls,
    coalesce(del.value:extras:byes::integer, 0) as byes,
    coalesce(del.value:extras:legbyes::integer, 0) as leg_byes,

    array_size(del.value:wickets) as wicket_count

from {{ ref('stg_raw_data') }} r,
lateral flatten(input => r.raw_file:innings) inn,
lateral flatten(input => inn.value:overs) ov,
lateral flatten(input => ov.value:deliveries) del