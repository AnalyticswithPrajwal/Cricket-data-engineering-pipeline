# V2 Data Model — Cricket Analytics

## Overview

The V2 data model transforms raw cricket JSON files into structured analytical datasets using dbt.

The transformation architecture contains three layers:

1. Staging
2. Intermediate
3. Marts

The mart layer contains three dimensions and three fact tables.

## 1. Staging Layer

The staging layer extracts structured information from the raw JSON payload.

| Model | Description | Materialisation |
|---|---|---|
| `stg_raw_data` | Selects raw JSON and source filename | View |
| `stg_match_info` | Extracts match date, season, venue, teams, toss and result | View |
| `stg_teams` | Extracts teams participating in each match | View |
| `stg_players` | Extracts players, teams and player identifiers | View |
| `stg_match_innings` | Extracts innings-level information | View |
| `stg_deliveries` | Flattens innings, overs and deliveries | View |

### Key transformations

- Extract nested JSON fields using Snowflake VARIANT notation.
- Flatten arrays using `LATERAL FLATTEN`.
- Cast fields into appropriate data types.
- Extract match, player, team and delivery information.
- Assign innings, over and delivery numbers.

## 2. Intermediate Layer

The intermediate layer contains reusable business transformations.

| Model | Description | Grain |
|---|---|---|
| `int_player_match_stats` | Calculates batter runs, balls faced, fours, sixes and strike rate | One row per batter per match and batting team |
| `int_team_match_stats` | Calculates team totals, extras, wickets, legal balls and run rate | One row per team per match innings |

These models aggregate the delivery-level data into analytical statistics.

## 3. Mart Layer

### Dimension Tables

#### dim_matches

Contains match-level descriptive information.

| Column | Description |
|---|---|
| `match_id` | Source filename used as match identifier |
| `match_date` | Match date |
| `season` | Cricket season |
| `city` | Match city |
| `venue` | Match venue |
| `match_type` | Match format |
| `gender` | Competition gender |
| `total_overs` | Scheduled match overs |
| `team1` | First participating team |
| `team2` | Second participating team |
| `toss_winner` | Team winning the toss |
| `toss_decision` | Decision after winning the toss |
| `winner` | Match-winning team |
| `win_by_runs` | Winning margin in runs |
| `win_by_wickets` | Winning margin in wickets |
| `player_of_match` | Player of the match |

**Grain:** One row per match.

**Key:** `match_id`.

#### dim_teams

Contains unique team names extracted from match data.

| Column | Description |
|---|---|
| `team_name` | Team name |

**Grain:** One row per team.

**Key:** `team_name`.

#### dim_players

Contains player identifiers, names and team associations.

| Column | Description |
|---|---|
| `player_id` | Player identifier from the source registry |
| `player_name` | Player name |
| `team_name` | Associated team |

**Grain:** One row per player ID, player name and team combination.

### Fact Tables

#### fact_deliveries

Contains ball-by-ball delivery information.

| Column | Description |
|---|---|
| `delivery_id` | Deterministic delivery identifier |
| `match_id` | Match identifier |
| `innings_number` | Innings number |
| `batting_team` | Batting team |
| `over_number` | Over number |
| `delivery_number` | Delivery number within the over |
| `batter` | Batter |
| `bowler` | Bowler |
| `non_striker` | Non-striker |
| `batter_runs` | Runs scored by batter |
| `extra_runs` | Extras on delivery |
| `total_runs` | Total runs on delivery |
| `wides` | Wide extras |
| `no_balls` | No-ball extras |
| `byes` | Bye extras |
| `leg_byes` | Leg-bye extras |
| `wicket_count` | Number of wickets recorded on delivery |

**Grain:** One row per delivery.

**Logical key:** `match_id + innings_number + over_number + delivery_number`.

**Materialisation:** Incremental.

#### fact_player_match_stats

Contains batter performance statistics for each match.

| Column | Description |
|---|---|
| `match_id` | Match identifier |
| `player_name` | Batter name |
| `batting_team` | Batting team |
| `runs_scored` | Total batter runs |
| `balls_faced` | Balls faced under the current project definition |
| `fours` | Number of fours |
| `sixes` | Number of sixes |
| `strike_rate` | Runs per 100 balls |
| `batting_performance` | Century, Half Century or Below 50 |

**Grain:** One row per batter per match and batting team.

#### fact_team_match_stats

Contains team innings-level performance statistics.

| Column | Description |
|---|---|
| `match_id` | Match identifier |
| `innings_number` | Innings number |
| `batting_team` | Batting team |
| `total_runs` | Total innings runs |
| `runs_from_bat` | Runs scored by batters |
| `total_extras` | Total extras |
| `wides` | Wide extras |
| `no_balls` | No-ball extras |
| `byes` | Bye extras |
| `leg_byes` | Leg-bye extras |
| `wickets` | Total wickets recorded |
| `legal_balls` | Legal deliveries |
| `overs_bowled` | Legal balls divided by six |
| `run_rate` | Runs per six legal balls |

**Grain:** One row per batting team per match innings.

## 4. Model Dependencies

```text
RAW_DATA
   |
   v
stg_raw_data
   |
   +--------------------+
   |         |          |
   v         v          v
stg_match  stg_teams  stg_players
_info
   |
   +----------------------+
   |
   v
stg_match_innings

stg_raw_data
   |
   v
stg_deliveries
   |
   +-----------------------------+
   |                             |
   v                             v
int_player_match_stats     int_team_match_stats
   |                             |
   v                             v
fact_player_match_stats    fact_team_match_stats

stg_deliveries
   |
   v
fact_deliveries

stg_match_info
   |
   v
dim_matches

stg_teams
   |
   v
dim_teams

stg_players
   |
   v
dim_players
```

## 5. Metric Definitions

| Metric | Definition |
|---|---|
| Runs scored | Sum of batter runs |
| Balls faced | Deliveries excluding wides; no-balls are currently included |
| Strike rate | Runs scored / balls faced × 100 |
| Team total | Sum of total runs, including extras |
| Legal balls | Deliveries excluding wides and no-balls |
| Run rate | Total runs / legal balls × 6 |
| Overs bowled | Legal balls / 6 |

Overs are stored as decimal values rather than cricket notation.

## 6. Incremental Strategy

The `fact_deliveries` model uses:

- Incremental materialisation.
- `delivery_id` as the unique key.
- `on_schema_change='sync_all_columns'`.
- A filter that selects matches not already present in the target table.

The delivery ID is generated using:

```sql
md5(
    concat_ws(
        '|',
        match_id,
        innings_number::varchar,
        over_number::varchar,
        delivery_number::varchar
    )
)
```

This creates a deterministic identifier based on delivery coordinates.

**Current limitation:** The incremental filter handles new matches but does not automatically process corrections to existing matches.

## 7. Data Quality Tests

Current dbt schema tests:

| Model | Test |
|---|---|
| `dim_teams` | `team_name` not null and unique |
| `dim_matches` | `match_id` not null and unique |
| `fact_deliveries` | `match_id` not null |
| `fact_player_match_stats` | `match_id`, `player_name`, `runs_scored` not null |
| `fact_team_match_stats` | `match_id`, `innings_number`, `batting_team` not null |

Total: 11 tests across 5 models.

## 8. Production Validation

| Check | Result |
|---|---:|
| Delivery rows | 3,305 |
| Non-null delivery IDs | 3,305 |
| Unique delivery IDs | 3,305 |
| dbt tests | Passed |

These results are from the production delivery fact table after a full refresh to populate delivery IDs.

## 9. Future Improvements

- Add relationships between fact and dimension models.
- Add accepted-value tests for match types and categorical fields.
- Add detailed dismissal and wicket information.
- Improve incremental processing for corrected match files.
- Extend bowling and player performance metrics.
- Add more comprehensive data reconciliation tests.
