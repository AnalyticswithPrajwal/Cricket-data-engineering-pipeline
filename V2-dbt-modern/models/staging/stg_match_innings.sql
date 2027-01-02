{{ config(materialized='view') }}

select
    r.filename as match_id,
    inn.index + 1 as innings_number,
    inn.value:team::varchar as batting_team,
    inn.value:target:runs::integer as target_runs,
    inn.value:target:overs::integer as target_overs,
    array_size(inn.value:overs) as total_overs
from {{ ref('stg_raw_data') }} r,
lateral flatten(input => r.raw_file:innings) inn