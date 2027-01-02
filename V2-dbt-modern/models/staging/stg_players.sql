{{ config(materialized='view') }}

select distinct
    r.filename as match_id,
    p.key::varchar as team_name,
    player.value::varchar as player_name,
    r.raw_file:info:registry:people[player.value::varchar]::varchar as player_id
from {{ ref('stg_raw_data') }} r,
lateral flatten(input => r.raw_file:info:players) p,
lateral flatten(input => p.value) player