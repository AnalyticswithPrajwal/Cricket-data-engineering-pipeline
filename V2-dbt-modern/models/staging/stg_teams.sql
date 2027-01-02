{{ config(materialized='view') }}

select distinct
    r.filename as match_id,
    team.value::varchar as team_name
from {{ ref('stg_raw_data') }} r,
lateral flatten(input => r.raw_file:info:teams) team