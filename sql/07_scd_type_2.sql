-- ============================================================
-- Retail360 | Chapter 07: Slowly Changing Dimension Type 2
-- Purpose:
--   Preserve customer history using SCD Type 2, detect
--   changes with HASH, and support point-in-time analysis.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.GOLD;


-- 1. Create a customer dimension that preserves historical versions.

CREATE OR REPLACE TABLE DIM_CUSTOMER (
    customer_key NUMBER AUTOINCREMENT START 1 INCREMENT 1 ORDER,
    customer_id NUMBER,
    full_name STRING,
    email STRING,
    city STRING,
    state STRING,
    hash_diff NUMBER,
    valid_from TIMESTAMP_NTZ,
    valid_to TIMESTAMP_NTZ,
    is_current BOOLEAN
);


-- 2. Create a staging view with customer attributes and a hash.
-- The hash helps identify changes in tracked attributes.

CREATE OR REPLACE VIEW STG_CUSTOMER AS
SELECT
    customer_id,
    full_name,
    email,
    city,
    state,
    HASH(full_name, email, city, state) AS hash_diff,
    updated_at
FROM RETAIL360_DB.SILVER.CUSTOMERS;


-- 3. Initial SCD Type 2 load.
-- Changed customers expire their old version and receive a new one.

MERGE INTO DIM_CUSTOMER d
USING (
    SELECT
        s.customer_id AS merge_key,
        s.*
    FROM STG_CUSTOMER s

    UNION ALL

    SELECT
        NULL AS merge_key,
        s.*
    FROM STG_CUSTOMER s
    JOIN DIM_CUSTOMER d
        ON d.customer_id = s.customer_id
       AND d.is_current
       AND d.hash_diff <> s.hash_diff
) s
ON d.customer_id = s.merge_key
AND d.is_current

WHEN MATCHED AND d.hash_diff <> s.hash_diff THEN
    UPDATE SET
        valid_to = s.updated_at,
        is_current = FALSE

WHEN NOT MATCHED THEN
    INSERT (
        customer_id,
        full_name,
        email,
        city,
        state,
        hash_diff,
        valid_from,
        valid_to,
        is_current
    )
    VALUES (
        s.customer_id,
        s.full_name,
        s.email,
        s.city,
        s.state,
        s.hash_diff,
        s.updated_at,
        '9999-12-31',
        TRUE
    );


-- 4. Inspect customer dimension records.

SELECT *
FROM DIM_CUSTOMER
ORDER BY customer_key
LIMIT 5;


-- 5. Simulate a customer address change.
-- Meera moves from Delhi to Bengaluru.

UPDATE RETAIL360_DB.SILVER.CUSTOMERS
SET
    city = 'Bengaluru',
    state = 'Karnataka',
    updated_at = '2026-11-01 14:00:00'
WHERE customer_id = 1007;


-- 6. Run the SCD Type 2 MERGE again to capture the change.

MERGE INTO DIM_CUSTOMER d
USING (
    SELECT
        s.customer_id AS merge_key,
        s.*
    FROM STG_CUSTOMER s

    UNION ALL

    SELECT
        NULL AS merge_key,
        s.*
    FROM STG_CUSTOMER s
    JOIN DIM_CUSTOMER d
        ON d.customer_id = s.customer_id
       AND d.is_current
       AND d.hash_diff <> s.hash_diff
) s
ON d.customer_id = s.merge_key
AND d.is_current

WHEN MATCHED AND d.hash_diff <> s.hash_diff THEN
    UPDATE SET
        valid_to = s.updated_at,
        is_current = FALSE

WHEN NOT MATCHED THEN
    INSERT (
        customer_id,
        full_name,
        email,
        city,
        state,
        hash_diff,
        valid_from,
        valid_to,
        is_current
    )
    VALUES (
        s.customer_id,
        s.full_name,
        s.email,
        s.city,
        s.state,
        s.hash_diff,
        s.updated_at,
        '9999-12-31',
        TRUE
    );


-- 7. Verify Meera's historical and current customer records.

SELECT
    customer_key,
    customer_id,
    full_name,
    city,
    valid_from,
    valid_to,
    is_current
FROM DIM_CUSTOMER
WHERE customer_id = 1007
ORDER BY valid_from;


-- 8. Point-in-time join:
-- Identify the customer's city when each order was placed.

SELECT
    f.order_id,
    f.order_ts,
    c.city AS city_at_order_time,
    SUM(f.line_amount) AS order_amount
FROM RETAIL360_DB.GOLD.FACT_SALES f
JOIN DIM_CUSTOMER c
    ON c.customer_id = f.customer_id
   AND f.order_ts >= c.valid_from
   AND f.order_ts < c.valid_to
WHERE f.customer_id = 1007
GROUP BY
    f.order_id,
    f.order_ts,
    c.city
ORDER BY f.order_ts;


-- ============================================================
-- End of Chapter 07
-- ============================================================
