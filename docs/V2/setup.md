# V2 AWS and Snowflake Ingestion Setup

## Overview

The V2 pipeline uses Amazon S3 as the source storage location and Snowpipe to ingest cricket JSON files into Snowflake.

The AWS ingestion layer is retained from V1. dbt is used only for downstream transformations.

## Ingestion Architecture

```text
Amazon S3
    |
    v
Snowflake Storage Integration
    |
    v
External Stage
    |
    v
Snowpipe
    |
    v
CRICKET_ANALYTICS.RAW.RAW_DATA
```

## Prerequisites

- AWS account.
- S3 bucket containing cricket JSON files.
- Snowflake account.
- Permission to create Snowflake storage integrations, stages and pipes.
- Appropriate AWS IAM permissions.
- Snowflake warehouse and database.

## 1. AWS S3 Setup

Create an S3 bucket and upload the cricket JSON source files.

Example structure:

```text
s3://<your-bucket-name>/
    cricket-data/
        match-1.json
        match-2.json
        match-3.json
```

Use your actual bucket and folder names when configuring Snowflake.

## 2. Snowflake Storage Integration

Create a Snowflake storage integration to allow Snowflake to access the S3 location securely.

Example configuration:

```sql
CREATE STORAGE INTEGRATION S3_INT
TYPE = EXTERNAL_STAGE
STORAGE_PROVIDER = S3
ENABLED = TRUE
STORAGE_AWS_ROLE_ARN = '<AWS_IAM_ROLE_ARN>'
STORAGE_ALLOWED_LOCATIONS = (
    's3://<your-bucket-name>/cricket-data/'
);
```

Retrieve the Snowflake-generated IAM information:

```sql
DESC INTEGRATION S3_INT;
```

Use the generated Snowflake IAM user and external ID when configuring the corresponding AWS IAM trust relationship.

The AWS IAM role must grant the required S3 permissions to the configured location.

## 3. Create the External Stage

```sql
CREATE STAGE CRICKET_ANALYTICS.RAW.S3_EXT_STAGE
URL = 's3://<your-bucket-name>/cricket-data/'
STORAGE_INTEGRATION = S3_INT
FILE_FORMAT = (
    TYPE = JSON
);
```

Verify that Snowflake can access the files:

```sql
LIST @CRICKET_ANALYTICS.RAW.S3_EXT_STAGE;
```

## 4. Create the Raw Table

```sql
CREATE TABLE IF NOT EXISTS
CRICKET_ANALYTICS.RAW.RAW_DATA (
    RAW_FILE VARIANT,
    FILENAME VARCHAR(100)
);
```

The raw table stores the JSON payload and its source filename.

## 5. Configure Snowpipe

Create the Snowpipe object using the external stage.

The exact notification configuration depends on the S3 event integration configured for the environment.

Example pipe definition:

```sql
CREATE PIPE CRICKET_ANALYTICS.RAW.S3_PIPE
AUTO_INGEST = TRUE
AS
COPY INTO CRICKET_ANALYTICS.RAW.RAW_DATA
(
    RAW_FILE,
    FILENAME
)
FROM (
    SELECT
        $1,
        METADATA$FILENAME
    FROM @CRICKET_ANALYTICS.RAW.S3_EXT_STAGE
)
FILE_FORMAT = (
    TYPE = JSON
);
```

Configure the corresponding S3 event notification and Snowflake notification integration according to the Snowpipe setup requirements.

## 6. Verify Ingestion

Check the raw table:

```sql
SELECT
    FILENAME,
    RAW_FILE
FROM CRICKET_ANALYTICS.RAW.RAW_DATA
LIMIT 10;
```

Check the number of ingested records:

```sql
SELECT
    COUNT(*) AS total_raw_records
FROM CRICKET_ANALYTICS.RAW.RAW_DATA;
```

## 7. Connect dbt to Snowflake

Configure a Snowflake connection in dbt.

The V2 project uses:

| Setting | Value |
|---|---|
| Database | `CRICKET_ANALYTICS` |
| Source schema | `RAW` |
| Development schema | `DBT_DEV` |
| Production schema | `DBT_PROD` |
| Warehouse | `COMPUTE_WH` |

The dbt source definition points to the existing raw table:

```yaml
version: 2

sources:
  - name: cricket_raw
    database: CRICKET_ANALYTICS
    schema: RAW
    tables:
      - name: RAW_DATA
        description: "Raw cricket JSON files ingested from AWS S3 through Snowpipe."
```

## 8. Run dbt Transformations

From the dbt project directory:

```bash
dbt deps
dbt debug
dbt build
dbt docs generate
```

dbt reads from the Snowflake RAW table and builds the staging, intermediate and mart models.

## Security Notes

- Do not commit AWS access keys or Snowflake credentials.
- Use IAM roles and Snowflake storage integrations rather than hardcoded credentials.
- Restrict S3 permissions to the required bucket and folder.
- Keep dbt profiles and secrets outside source control.
- Use environment-specific credentials and permissions.

## Important

The AWS S3 and Snowpipe ingestion architecture is shared by V1 and V2.

V2 changes the transformation and orchestration approach by using dbt instead of the original Snowflake Streams and Tasks transformation workflow.
