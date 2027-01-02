{{ config(materialized='view') }}

select
    filename as match_id,
    raw_file:info:dates[0]::date as match_date,
    raw_file:info:season::varchar as season,
    raw_file:info:city::varchar as city,
    raw_file:info:venue::varchar as venue,
    raw_file:info:match_type::varchar as match_type,
    raw_file:info:gender::varchar as gender,
    raw_file:info:overs::integer as total_overs,
    raw_file:info:teams[0]::varchar as team1,
    raw_file:info:teams[1]::varchar as team2,
    raw_file:info:toss:winner::varchar as toss_winner,
    raw_file:info:toss:decision::varchar as toss_decision,
    raw_file:info:outcome:winner::varchar as winner,
    raw_file:info:outcome:by:runs::integer as win_by_runs,
    raw_file:info:outcome:by:wickets::integer as win_by_wickets,
    raw_file:info:player_of_match[0]::varchar as player_of_match

from {{ ref('stg_raw_data') }}