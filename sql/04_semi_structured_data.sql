-- ============================================================
-- Retail360 | Chapter 04: Semi-Structured Data
-- Purpose:
--   Explore JSON data using VARIANT paths, extract typed
--   columns, flatten arrays, and handle invalid values safely.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.BRONZE;


-- 1. Extract nested JSON fields using paths and type casting.

SELECT
    v:event_id::STRING AS event_id,
    v:event_type::STRING AS event_type,
    v:user.customer_id::NUMBER AS customer_id,
    v:user.device.type::STRING AS device_type,
    v:items AS items
FROM EVENTS
LIMIT 10;


-- 2. Count events by event type.

SELECT
    v:event_type::STRING AS event_type,
    COUNT(*) AS events
FROM EVENTS
GROUP BY 1
ORDER BY events DESC;


-- 3. FLATTEN: create one row for each element in the items array.

SELECT
    e.v:event_id::STRING AS event_id,
    e.v:event_type::STRING AS event_type,
    i.index AS item_no,
    i.value:product_id::NUMBER AS product_id,
    i.value:qty::NUMBER AS qty
FROM EVENTS e,
     LATERAL FLATTEN(INPUT => e.v:items) i
LIMIT 10;


-- 4. Create a typed EVENTS table in the Silver layer.

CREATE OR REPLACE TABLE RETAIL360_DB.SILVER.EVENTS AS
SELECT
    v:event_id::STRING AS event_id,
    v:event_ts::TIMESTAMP_NTZ AS event_ts,
    v:event_type::STRING AS event_type,
    v:session_id::STRING AS session_id,
    v:page::STRING AS page,
    v:user.customer_id::NUMBER AS customer_id,
    v:user.device.type::STRING AS device_type,
    v:user.device.os::STRING AS device_os,
    v:order_id::NUMBER AS order_id
FROM RETAIL360_DB.BRONZE.EVENTS;


-- 5. Flatten event items into a separate Silver table.

CREATE OR REPLACE TABLE RETAIL360_DB.SILVER.EVENT_ITEMS AS
SELECT
    e.v:event_id::STRING AS event_id,
    e.v:event_type::STRING AS event_type,
    i.value:product_id::NUMBER AS product_id,
    i.value:qty::NUMBER AS qty
FROM RETAIL360_DB.BRONZE.EVENTS e,
     LATERAL FLATTEN(INPUT => e.v:items) i;


-- 6. Identify item quantities that cannot be converted to numbers.

SELECT
    e.v:event_id::STRING AS event_id,
    e.v:event_type::STRING AS event_type,
    e.v:order_id::NUMBER AS order_id,
    i.value AS item
FROM RETAIL360_DB.BRONZE.EVENTS e,
     LATERAL FLATTEN(INPUT => e.v:items) i
WHERE TRY_TO_NUMBER(i.value:qty::STRING) IS NULL;


-- 7. Rebuild EVENT_ITEMS using safe numeric conversion.
-- TRY_TO_NUMBER returns NULL instead of raising a conversion error.

CREATE OR REPLACE TABLE RETAIL360_DB.SILVER.EVENT_ITEMS AS
SELECT
    e.v:event_id::STRING AS event_id,
    e.v:event_type::STRING AS event_type,
    i.value:product_id::NUMBER AS product_id,
    TRY_TO_NUMBER(i.value:qty::STRING) AS qty
FROM RETAIL360_DB.BRONZE.EVENTS e,
     LATERAL FLATTEN(INPUT => e.v:items) i;


-- Review item counts, total units, and invalid quantities.

SELECT
    event_type,
    COUNT(*) AS item_rows,
    SUM(qty) AS units,
    COUNT_IF(qty IS NULL) AS bad_qty
FROM RETAIL360_DB.SILVER.EVENT_ITEMS
GROUP BY event_type;


-- 8. Analyze sessions and conversion by device type.

SELECT
    device_type,
    COUNT(DISTINCT session_id) AS sessions,
    COUNT(*) AS events,
    ROUND(events / sessions, 1) AS events_per_session,
    COUNT(DISTINCT IFF(event_type = 'purchase', session_id, NULL))
        AS purchase_sessions,
    ROUND(purchase_sessions * 100 / sessions, 1) AS conversion_pct
FROM RETAIL360_DB.SILVER.EVENTS
GROUP BY device_type
ORDER BY sessions DESC;


-- ============================================================
-- End of Chapter 04
-- ============================================================
