# V2 Architecture — Modern dbt Pipeline

## Overview

The V2 implementation uses AWS S3, Snowflake, Snowpipe and dbt to build an analytics-ready cricket data pipeline.

Unlike V1, where Snowflake Streams and Tasks manage downstream transformations, V2 uses dbt models to organise transformations into staging, intermediate and mart layers.

Snowpipe remains responsible for ingestion.

## Architecture Flow

```text
                 AWS S3
            Cricket JSON Files
                    |
                    v
              Snowflake
                Snowpipe
                    |
                    v
              RAW Schema
               RAW_DATA
                    |
                    v
              dbt Staging
                    |
                    v
            Intermediate Models
                    |
                    v
              Mart Models
                    |
             +------+------+
             |             |
             v             v
        Dimensions       Facts
             |             |
             +------+------+
                    |
                    v
           Analytical Queries
```

## Architecture Components

| Component | Responsibility |
|---|---|
| AWS S3 | Stores cricket match JSON files |
| Snowflake Storage Integration | Provides secure access to the configured S3 location |
| External Stage | References the S3 data location |
| Snowpipe | Loads new files into Snowflake |
| RAW Schema | Stores ingested JSON data |
| dbt Staging | Extracts and standardises raw fields |
| dbt Intermediate | Calculates player and team match statistics |
| dbt Marts | Creates analytical fact and dimension tables |
| dbt Job | Executes the production transformation workflow |

## dbt Transformation Layers

### 1. Staging

Staging models extract structured fields from the raw JSON data.

Models include:

- `stg_raw_data`
- `stg_match_info`
- `stg_teams`
- `stg_players`
- `stg_match_innings`
- `stg_deliveries`

These models are materialised as views.

### 2. Intermediate

Intermediate models perform reusable business transformations.

Models include:

- `int_player_match_stats`
- `int_team_match_stats`

They aggregate delivery-level data into player-match and team-innings statistics.

### 3. Marts

The mart layer provides analytics-ready tables.

**Dimensions:**
- `dim_matches`
- `dim_teams`
- `dim_players`

**Facts:**
- `fact_deliveries`
- `fact_player_match_stats`
- `fact_team_match_stats`

## Incremental Processing

`fact_deliveries` uses dbt incremental materialisation.

A deterministic `delivery_id` is generated using an MD5 hash of:

`match_id + innings_number + over_number + delivery_number`

The incremental filter processes matches that do not already exist in the target table.

This avoids rebuilding all delivery records when new matches arrive.

**Limitation:** The current filter does not automatically refresh existing matches when their source files are corrected or reloaded.

## Development and Production

The project uses separate dbt schemas:

| Environment | Schema |
|---|---|
| Development | `DBT_DEV` |
| Production | `DBT_PROD` |

The production dbt job runs:

```bash
dbt build
```

The schedule is currently paused to avoid unnecessary warehouse credits while the project is being finalised.

## V1 to V2 Evolution

| Area | V1 | V2 |
|---|---|---|
| Ingestion | Snowpipe | Snowpipe |
| Transformation | Snowflake SQL | dbt models |
| Orchestration | Snowflake Tasks | dbt job |
| Change processing | Snowflake Streams | Incremental dbt model for new matches |
| Data quality | SQL validation | dbt schema tests |
| Documentation | SQL documentation | dbt documentation |

V2 retains the Snowflake ingestion architecture and introduces dbt for modular, testable and maintainable transformations.
