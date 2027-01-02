# Cricket Data Engineering Pipeline

An end-to-end cricket data engineering project built using **AWS S3, Snowflake, Snowpipe and dbt**. This project demonstrates the evolution of a data pipeline through two implementations: a Snowflake-native approach (V1) and a modern dbt-based transformation architecture (V2).

**V1 architecture:** AWS S3 → Snowpipe → Snowflake RAW → Stream → Tasks → staging → DW.

**V2 architecture:** AWS S3 → Snowpipe → Snowflake RAW → dbt staging → intermediate → analytics marts.

---

## Project Overview

The objective of this project is to ingest cricket match data stored as JSON files in Amazon S3, transform it using Snowflake and dbt, and produce structured datasets for analytical workloads.

The project showcases two versions:

| Version | Implementation | Description |
|---|---|---|
| V1 — Snowflake Native | Snowpipe, Streams, Tasks and SQL | Initial pipeline using Snowflake-native transformation and orchestration |
| V2 — Modern dbt | Snowpipe, Snowflake and dbt | Modular transformation architecture with testing, documentation and incremental models |

V2 retains Snowpipe for ingestion and uses dbt to manage downstream transformations.

## Architecture

### V1 — Snowflake Native Pipeline

**Data flow:**

`AWS S3 → Snowpipe → RAW → Stream → Tasks → STAGING → DW`

- Cricket JSON files are stored in Amazon S3.
- Snowpipe loads new files into Snowflake RAW tables.
- Snowflake Streams capture changes in the raw data.
- Snowflake Tasks execute SQL transformations.
- Structured data is written to staging and data warehouse tables.

### V2 — Modern dbt Pipeline

**Data flow:**

`AWS S3 → Snowpipe → RAW → dbt staging → intermediate → marts`

- Snowpipe ingests new cricket JSON files into Snowflake.
- dbt staging models extract and standardise raw JSON fields.
- Intermediate models calculate player and team match statistics.
- Mart models provide dimension and fact tables for analysis.
- dbt tests validate configured data-quality rules.

### V2 Data Layers

| Layer | Purpose |
|---|---|
| RAW | Stores ingested cricket JSON data |
| STAGING | Extracts and standardises match, team, player and delivery data |
| INTERMEDIATE | Calculates player-match and team-match statistics |
| MARTS | Provides analytical dimensions and fact tables |

---

## Data Model

The V2 analytics layer contains **3 dimension tables and 3 fact tables**.

### Dimension tables

| Model | Description | Grain / key |
|---|---|---|
| `dim_matches` | Match information including date, venue, teams, toss and result | One row per match; `match_id` |
| `dim_teams` | Unique cricket teams | One row per team; `team_name` |
| `dim_players` | Player information associated with teams | One row per player ID, name and team combination |

### Fact tables

| Model | Description | Grain / key |
|---|---|---|
| `fact_deliveries` | Ball-by-ball delivery information | One row per delivery; match + innings + over + delivery |
| `fact_player_match_stats` | Batter performance by match | One row per batter per match and batting team |
| `fact_team_match_stats` | Batting-team performance by innings | One row per batting team per match innings |

### Delivery identifier

The `fact_deliveries` model generates a deterministic `delivery_id` using an MD5 hash of:

`match_id + innings_number + over_number + delivery_number`

This creates a repeatable identifier for each delivery based on its match and delivery coordinates.

---

## Design Decisions

### 1. Incremental delivery processing

`fact_deliveries` uses dbt incremental materialisation to process new matches without rebuilding the entire delivery fact table on every run.

The current implementation identifies new matches by checking whether their `match_id` already exists in the target table.

**Limitation:** Corrections or reloads to existing match files are not automatically processed by this incremental filter. A future improvement would support match-level rebuilding or more robust merge logic.

### 2. Deterministic delivery IDs

A delivery ID is generated from the match, innings, over and delivery coordinates.

This provides a consistent identifier for the same delivery and allows uniqueness and null checks to be performed.

### 3. Why dbt replaced Snowflake transformation tasks

V1 uses Snowflake Streams and Tasks to manage transformations.

V2 moves transformation logic into dbt, providing:

- Modular SQL models.
- Explicit model dependencies using `ref()`.
- Built-in data-quality testing.
- Generated model documentation.
- Separate development and production targets.
- More maintainable transformation workflows.

Snowflake remains the data platform, and Snowpipe remains responsible for ingestion.

### 4. Why Snowpipe is used

Snowpipe supports continuous file ingestion from the configured Amazon S3 stage without relying on a manually scheduled bulk-loading process.

This keeps the ingestion layer separate from downstream transformation logic.

### 5. Development and production separation

The project uses separate dbt schemas:

- Development: `CRICKET_ANALYTICS.DBT_DEV`
- Production: `CRICKET_ANALYTICS.DBT_PROD`

This supports development and validation before production deployment.

---

## Data Quality and Testing

The current dbt schema tests contain **11 tests across 5 models**.

| Model | Test coverage |
|---|---|
| `dim_teams` | `team_name`: not null, unique |
| `dim_matches` | `match_id`: not null, unique |
| `fact_deliveries` | `match_id`: not null |
| `fact_player_match_stats` | `match_id`, `player_name`, `runs_scored`: not null |
| `fact_team_match_stats` | `match_id`, `innings_number`, `batting_team`: not null |

The current tests validate:

- Required fields are populated.
- Match identifiers are unique.
- Team identifiers are unique.
- Required fact-table attributes are not null.

Relationship tests between fact and dimension tables and accepted-value tests for categorical fields are identified as future improvements; they are not included in the current 11-test count.

### Production validation results

The delivery fact table was rebuilt once using a full refresh to populate the newly introduced delivery IDs.

| Validation | Result |
|---|---:|
| Total delivery rows | 3,305 |
| Non-null delivery IDs | 3,305 |
| Unique delivery IDs | 3,305 |
| dbt test run | Passed |

All 3,305 delivery records had non-null and unique delivery IDs in the validated production table.

---

## Metric Definitions

| Metric | Definition | Business logic |
|---|---|---|
| Runs scored | Sum of batter runs | Excludes extras |
| Strike rate | Runs scored ÷ balls faced × 100 | Current model excludes wides but includes no-balls in balls faced |
| Team total | Sum of total runs | Includes batter runs and extras |
| Run rate | Total runs ÷ legal balls × 6 | Wides and no-balls are excluded from legal-ball count |
| Economy rate | Bowler runs conceded ÷ legal balls × 6 | Current analytical query excludes byes and leg-byes from runs conceded |
| Overs bowled | Legal balls ÷ 6 | Stored as decimal overs, not cricket notation |
| Wides | Sum of wide extras | Tracked separately |
| No-balls | Sum of no-ball extras | Tracked separately |

These definitions describe the current implementation and can be refined as additional cricket scoring rules are incorporated.

---

## Getting Started

### Prerequisites

- AWS account and S3 bucket.
- Snowflake account.
- Snowflake storage integration with appropriate S3 permissions.
- Snowpipe configured for the S3 source.
- dbt account with a Snowflake connection, or a local dbt Core environment.
- Git.

### Snowflake objects

The project uses the following Snowflake objects:

| Object | Name |
|---|---|
| Database | `CRICKET_ANALYTICS` |
| Raw schema | `RAW` |
| Staging schema | `STAGING` |
| Development schema | `DBT_DEV` |
| Production schema | `DBT_PROD` |
| Warehouse | `COMPUTE_WH` |
| Storage integration | `S3_INT` |
| External stage | `RAW.S3_EXT_STAGE` |
| Snowpipe | `RAW.S3_PIPE` |
| Raw table | `RAW.RAW_DATA` |

The raw table contains:

- `RAW_FILE` — raw cricket JSON stored as VARIANT.
- `FILENAME` — source file name.

### dbt profile configuration

For a local dbt Core setup, create a `profiles.yml` file in your local dbt profiles directory.

```yaml
cricket_analytics:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: <your_snowflake_account>
      user: <your_snowflake_user>
      password: <your_snowflake_password>
      role: <your_snowflake_role>
      database: CRICKET_ANALYTICS
      warehouse: COMPUTE_WH
      schema: DBT_DEV
      threads: 4
```

Use your own credentials and authentication method. Never commit passwords, private keys or other secrets to GitHub.

### Run the dbt project

From the dbt project directory:

```bash
dbt deps
dbt debug
dbt build
dbt docs generate
```

Command purpose:

| Command | Purpose |
|---|---|
| `dbt deps` | Installs configured dbt package dependencies |
| `dbt debug` | Checks the dbt connection and configuration |
| `dbt build` | Builds models and executes configured tests |
| `dbt docs generate` | Generates dbt project documentation |

The current project does not require an external dbt package for delivery ID generation.

---

## Production Scheduling

The production dbt job uses:

```bash
dbt build
```

The production schedule is currently paused to avoid unnecessary recurring warehouse usage and compute credits while the project is being finalised.

The schedule can be re-enabled when continuous scheduled processing is required.

The V1 Snowflake Streams and Tasks SQL is retained for reference. Avoid running legacy transformation tasks in parallel with V2 if both implementations write to the same target tables.

---

## V1 vs V2 Comparison

| Feature | V1 — Snowflake Native | V2 — Modern dbt |
|---|---|---|
| Ingestion | Snowpipe | Snowpipe |
| Transformation | Snowflake SQL | dbt SQL models |
| Orchestration | Snowflake Tasks | dbt job |
| Change processing | Snowflake Streams | Incremental dbt model for new matches |
| Data modelling | Snowflake tables | Staging, intermediate and marts |
| Testing | SQL validation | dbt schema tests |
| Documentation | SQL and project documentation | dbt documentation |
| Development workflow | Snowflake SQL | Modular dbt project |

**Why V2?**

V2 improves transformation organisation, maintainability, testing and documentation while retaining the existing Snowflake-based ingestion architecture.

V1 is preserved as the original implementation and reference. V2 is the current implementation.

---

## Author

**Prajwal**

GitHub: [AnalyticswithPrajwal](https://github.com/AnalyticswithPrajwal)

Project repository: [Cricket Data Engineering Pipeline](https://github.com/AnalyticswithPrajwal/Cricket-data-engineering-pipeline)
