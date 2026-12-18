-- ============================================================
-- Retail360 | Chapter 02: Stages and File Formats
-- Purpose:
--   Configure CSV and JSON file formats, create an internal
--   landing stage, and inspect source files before ingestion.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.BRONZE;


-- 1. Define the CSV file format.

CREATE OR REPLACE FILE FORMAT CSV_FF
    TYPE = CSV
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('', 'NULL')
    EMPTY_FIELD_AS_NULL = TRUE;


-- 2. Define the JSON file format.

CREATE OR REPLACE FILE FORMAT JSON_FF
    TYPE = JSON;


-- 3. Create an internal stage.
-- This is the landing area for source data files.

CREATE OR REPLACE STAGE LANDING
    DIRECTORY = (ENABLE = TRUE)
    COMMENT = 'Daily drops from the Retail360 source systems';


-- 4. Verify the stage.

SHOW STAGES IN SCHEMA RETAIL360_DB.BRONZE;


-- 5. List files available in the landing stage.

LIST @RETAIL360_DB.BRONZE.LANDING;


-- 6. Preview the orders CSV file before loading.

SELECT
    $1, $2, $3, $4, $5, $6, $7
FROM @LANDING/orders_20261101.csv
    (FILE_FORMAT => 'CSV_FF')
LIMIT 10;


-- 7. Inspect source file metadata.
-- Identify the source filename and row number.

SELECT
    METADATA$FILENAME AS file_name,
    METADATA$FILE_ROW_NUMBER AS line_no,
    $1 AS order_id,
    $3 AS order_ts,
    $4 AS status
FROM @LANDING
    (FILE_FORMAT => 'CSV_FF',
     PATTERN => '.*orders_.*[.]csv')
LIMIT 10;


-- 8. Profile orders by status before ingestion.

SELECT
    $4 AS status,
    COUNT(*) AS row_count
FROM @LANDING/orders_20261101.csv
    (FILE_FORMAT => 'CSV_FF')
GROUP BY $4
ORDER BY row_count DESC;


-- 9. Preview JSON event records.
-- Each JSON record is returned as a VARIANT value.

SELECT $1
FROM @LANDING/events_20261101.json
    (FILE_FORMAT => 'JSON_FF')
LIMIT 5;


-- ============================================================
-- End of Chapter 02
-- ============================================================
