{{ config(materialized='view') }}

select
    RAW_FILE as raw_file,
    FILENAME as filename
from {{ source('cricket_raw', 'RAW_DATA') }}
