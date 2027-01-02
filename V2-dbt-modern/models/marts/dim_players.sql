{{ config(materialized='table') }}

select distinct
    player_id,
    player_name,
    team_name
from {{ ref('stg_players') }}