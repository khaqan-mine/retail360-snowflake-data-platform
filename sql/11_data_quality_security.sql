-- ============================================================
-- Retail360 | Chapter 11: Data Quality and Data Security
-- Purpose:
--   Validate data quality, investigate failures, create
--   an analyst role, and protect customer email addresses
--   using a Snowflake masking policy.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.GOLD;


-- 1. Create a view that reports failed data quality checks.
-- Each check returns the number of rows that violate a rule.

CREATE OR REPLACE VIEW DQ_CHECKS AS

SELECT
    'orders without customer' AS check_name,
    COUNT(*) AS failed_rows
FROM SILVER.ORDERS o
LEFT JOIN SILVER.CUSTOMERS c
    ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL

UNION ALL

SELECT
    'orders without items',
    COUNT(*)
FROM SILVER.ORDERS o
WHERE NOT EXISTS (
    SELECT 1
    FROM SILVER.ORDER_ITEMS i
    WHERE i.order_id = o.order_id
)

UNION ALL

SELECT
    'items without order',
    COUNT(*)
FROM SILVER.ORDER_ITEMS i
LEFT JOIN SILVER.ORDERS o
    ON o.order_id = i.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'items without product',
    COUNT(*)
FROM SILVER.ORDER_ITEMS i
LEFT JOIN SILVER.PRODUCTS p
    ON p.product_id = i.product_id
WHERE p.product_id IS NULL

UNION ALL

SELECT
    'duplicate order ids',
    COUNT(*) - COUNT(DISTINCT order_id)
FROM SILVER.ORDERS

UNION ALL

SELECT
    'zero or negative amounts',
    COUNT(*)
FROM SILVER.ORDER_ITEMS
WHERE line_amount <= 0

UNION ALL

SELECT
    'orders in the future',
    COUNT(*)
FROM SILVER.ORDERS
WHERE order_ts > CURRENT_TIMESTAMP()

UNION ALL

SELECT
    'invalid emails',
    COUNT(*)
FROM SILVER.CUSTOMERS
WHERE email IS NULL
   OR NOT RLIKE(email, '^[^@ ]+@[^@ ]+[.][a-z]+$')

UNION ALL

SELECT
    'more than one current version',
    COUNT(*)
FROM (
    SELECT customer_id
    FROM DIM_CUSTOMER
    WHERE is_current
    GROUP BY customer_id
    HAVING COUNT(*) > 1
)

UNION ALL

SELECT
    'fact status out of sync',
    COUNT(*)
FROM FACT_SALES f
JOIN SILVER.ORDERS o
    ON o.order_id = f.order_id
WHERE f.status <> o.status;


-- Review all data quality checks.

SELECT *
FROM DQ_CHECKS;


-- 2. Display only checks with failures.

SELECT *
FROM DQ_CHECKS
WHERE failed_rows > 0;


-- Investigate order status mismatches between Gold and Silver.

SELECT
    f.order_id,
    f.order_item_id,
    f.status AS fact_status,
    o.status AS silver_status
FROM FACT_SALES f
JOIN SILVER.ORDERS o
    ON o.order_id = f.order_id
WHERE f.status <> o.status;


-- 3. Correct the fact status mismatch by rebuilding the fact table.

CREATE OR REPLACE TABLE FACT_SALES AS
SELECT
    i.order_item_id,
    i.order_id,
    TO_NUMBER(TO_CHAR(o.order_date, 'YYYYMMDD')) AS date_key,
    o.customer_id,
    i.product_id,
    o.order_ts,
    o.status,
    o.payment_method,
    i.quantity,
    i.unit_price,
    i.discount_pct,
    i.line_amount
FROM SILVER.ORDER_ITEMS i
JOIN SILVER.ORDERS o
    ON o.order_id = i.order_id;


-- Run the quality checks again.

SELECT *
FROM DQ_CHECKS
WHERE failed_rows > 0;


-- 4. Create a read-only analyst role with access to Gold data.

USE ROLE ACCOUNTADMIN;

CREATE ROLE IF NOT EXISTS ANALYST_ROLE;

SET me = CURRENT_USER();

GRANT ROLE ANALYST_ROLE TO USER IDENTIFIER($me);

GRANT USAGE ON WAREHOUSE RETAIL360_WH
    TO ROLE ANALYST_ROLE;

GRANT USAGE ON DATABASE RETAIL360_DB
    TO ROLE ANALYST_ROLE;

GRANT USAGE ON SCHEMA RETAIL360_DB.GOLD
    TO ROLE ANALYST_ROLE;

GRANT SELECT ON ALL TABLES IN SCHEMA RETAIL360_DB.GOLD
    TO ROLE ANALYST_ROLE;


-- 5. Grant the data engineering role permissions
-- to create and apply masking policies.

GRANT CREATE MASKING POLICY
    ON SCHEMA RETAIL360_DB.GOLD
    TO ROLE DE_ROLE;

GRANT APPLY MASKING POLICY
    ON ACCOUNT
    TO ROLE DE_ROLE;


-- 6. Create an email masking policy.
-- Data engineers and account administrators see full emails.
-- Other roles see masked email addresses.

USE ROLE DE_ROLE;

CREATE OR REPLACE MASKING POLICY EMAIL_MASK
    AS (val STRING)
    RETURNS STRING ->
    CASE
        WHEN CURRENT_ROLE() IN ('DE_ROLE', 'ACCOUNTADMIN')
            THEN val
        ELSE REGEXP_REPLACE(val, '^[^@]+', '*****')
    END;


-- Apply the policy to the customer dimension email column.

ALTER TABLE DIM_CUSTOMER
    MODIFY COLUMN email
    SET MASKING POLICY EMAIL_MASK;


-- Preview customer emails as a data engineer.

SELECT
    customer_id,
    full_name,
    email,
    city
FROM DIM_CUSTOMER
WHERE is_current
ORDER BY customer_id
LIMIT 5;


-- 7. Switch to the analyst role and test email masking.

USE ROLE ANALYST_ROLE;

SELECT
    customer_id,
    full_name,
    email,
    city
FROM RETAIL360_DB.GOLD.DIM_CUSTOMER
WHERE is_current
ORDER BY customer_id
LIMIT 5;


-- Switch back to the data engineering role.

USE ROLE DE_ROLE;


-- ============================================================
-- End of Chapter 11
-- ============================================================
