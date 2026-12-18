-- ============================================================
-- Retail360 | Chapter 10: Dynamic Tables
-- Purpose:
--   Automatically maintain query results using Dynamic Tables
--   and demonstrate target lag, incremental refresh, and
--   refresh monitoring.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.GOLD;


-- 1. Create a daily category sales Dynamic Table.
-- Snowflake maintains the result to meet the one-hour target lag.

CREATE OR REPLACE DYNAMIC TABLE DT_DAILY_CATEGORY_SALES
    TARGET_LAG = '1 hour'
    WAREHOUSE = RETAIL360_WH
AS
SELECT
    o.order_date,
    p.category,
    COUNT(*) AS order_lines,
    SUM(i.quantity) AS units,
    SUM(i.line_amount) AS revenue
FROM SILVER.ORDERS o
JOIN SILVER.ORDER_ITEMS i
    ON i.order_id = o.order_id
JOIN SILVER.PRODUCTS p
    ON p.product_id = i.product_id
WHERE o.status <> 'CANCELLED'
GROUP BY
    o.order_date,
    p.category;


-- 2. Create an event-items Dynamic Table directly from Bronze JSON.
-- FLATTEN expands the items array into individual rows.

CREATE OR REPLACE DYNAMIC TABLE RETAIL360_DB.SILVER.DT_EVENT_ITEMS
    TARGET_LAG = '1 hour'
    WAREHOUSE = RETAIL360_WH
AS
SELECT
    e.v:event_id::STRING AS event_id,
    e.v:event_ts::TIMESTAMP_NTZ AS event_ts,
    e.v:event_type::STRING AS event_type,
    i.value:product_id::NUMBER AS product_id,
    TRY_TO_NUMBER(i.value:qty::STRING) AS qty
FROM RETAIL360_DB.BRONZE.EVENTS e,
     LATERAL FLATTEN(INPUT => e.v:items) i;


-- Inspect Dynamic Tables in the database.

SHOW DYNAMIC TABLES IN DATABASE RETAIL360_DB
->> SELECT
    "name",
    "schema_name",
    "target_lag",
    "refresh_mode",
    "scheduling_state",
    "rows"
FROM $1;


-- Preview daily category sales.

SELECT *
FROM DT_DAILY_CATEGORY_SALES
ORDER BY order_date, revenue DESC
LIMIT 10;


-- 3. Recreate the sales Dynamic Table with incremental refresh requested.

CREATE OR REPLACE DYNAMIC TABLE DT_DAILY_CATEGORY_SALES
    TARGET_LAG = '1 hour'
    WAREHOUSE = RETAIL360_WH
    REFRESH_MODE = INCREMENTAL
AS
SELECT
    o.order_date,
    p.category,
    COUNT(*) AS order_lines,
    SUM(i.quantity) AS units,
    SUM(i.line_amount) AS revenue
FROM SILVER.ORDERS o
JOIN SILVER.ORDER_ITEMS i
    ON i.order_id = o.order_id
JOIN SILVER.PRODUCTS p
    ON p.product_id = i.product_id
WHERE o.status <> 'CANCELLED'
GROUP BY
    o.order_date,
    p.category;


-- 4. Find large Electronics orders on 3 November 2026.
-- Identify a candidate for a late cancellation.

SELECT
    o.order_id,
    o.order_date,
    o.status,
    p.category,
    i.line_amount
FROM SILVER.ORDERS o
JOIN SILVER.ORDER_ITEMS i
    ON i.order_id = o.order_id
JOIN SILVER.PRODUCTS p
    ON p.product_id = i.product_id
WHERE o.order_date = '2026-11-03'
  AND p.category = 'Electronics'
  AND o.status = 'PLACED'
ORDER BY i.line_amount DESC
LIMIT 3;


-- Check the current aggregate before the cancellation.

SELECT *
FROM DT_DAILY_CATEGORY_SALES
WHERE order_date = '2026-11-03'
  AND category = 'Electronics';


-- Simulate a late cancellation.

UPDATE SILVER.ORDERS
SET
    status = 'CANCELLED',
    updated_at = '2026-11-03 23:15:00'
WHERE order_id = 502984;


-- 5. Request an immediate refresh instead of waiting for the target lag.

ALTER DYNAMIC TABLE DT_DAILY_CATEGORY_SALES REFRESH;


-- Check the aggregate after refresh.

SELECT *
FROM DT_DAILY_CATEGORY_SALES
WHERE order_date = '2026-11-03'
  AND category = 'Electronics';


-- Inspect Dynamic Table refresh history.

SELECT
    name,
    state,
    refresh_action,
    refresh_trigger,
    data_timestamp
FROM TABLE(
    INFORMATION_SCHEMA.DYNAMIC_TABLE_REFRESH_HISTORY(
        NAME => 'RETAIL360_DB.GOLD.DT_DAILY_CATEGORY_SALES'
    )
)
ORDER BY data_timestamp;


-- 6. Suspend Dynamic Tables when refreshes are not required.

ALTER DYNAMIC TABLE DT_DAILY_CATEGORY_SALES SUSPEND;

ALTER DYNAMIC TABLE RETAIL360_DB.SILVER.DT_EVENT_ITEMS SUSPEND;


-- ============================================================
-- End of Chapter 10
-- ============================================================
