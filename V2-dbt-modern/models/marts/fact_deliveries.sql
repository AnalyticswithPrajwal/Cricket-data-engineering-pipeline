
{{
    config(
        materialized='incremental',
        unique_key='delivery_id',
        on_schema_change='sync_all_columns'
    )
}}

select
    md5(
        concat_ws(
            '|',
            match_id,
            innings_number::varchar,
            over_number::varchar,
            delivery_number::varchar
        )
    ) as delivery_id,

    match_id,
    innings_number,
    batting_team,
    over_number,
    delivery_number,
    batter,
    bowler,
    non_striker,
    batter_runs,
    extra_runs,
    total_runs,
    wides,
    no_balls,
    byes,
    leg_byes,
    wicket_count

from {{ ref('stg_deliveries') }}

{% if is_incremental() %}
where match_id not in (
    select distinct match_id
    from {{ this }}
)
{% endif %}
