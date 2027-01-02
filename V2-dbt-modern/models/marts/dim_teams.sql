{{ config(materialized='table') }}

select distinct
    team_name
from {{ ref('stg_teams') }}