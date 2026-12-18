-- ============================================================
-- Retail360 | Chapter 06: Gold Dimensional Modelling
-- Purpose:
--   Build date and product dimensions, create the sales fact
--   table, and demonstrate analytical star-schema queries.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.GOLD;


-- 1. Create a date dimension using GENERATOR and ROW_NUMBER.
-- Covers 2025-01-01 through 2027-01-01.

CREATE OR REPLACE TABLE DIM_DATE AS
SELECT
    TO_NUMBER(TO_CHAR(d, 'YYYYMMDD')) AS date_key,
    d AS full_date,
    YEAR(d) AS year,
    QUARTER(d) AS quarter,
    MONTH(d) AS month,
    MONTHNAME(d) AS month_name,
    DAYNAME(d) AS day_name,
    DAYOFWEEKISO(d) IN (6, 7) AS is_weekend
FROM (
    SELECT
        DATEADD(
            DAY,
            ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1,
            '2025-01-01'::DATE
        ) AS d
    FROM TABLE(GENERATOR(ROWCOUNT => 731))
);


-- Inspect dates for December 2026.

SELECT *
FROM DIM_DATE
WHERE full_date BETWEEN '2026-12-01' AND '2026-12-15';


-- 2. Create the product dimension.

CREATE OR REPLACE TABLE DIM_PRODUCT AS
SELECT
    product_id,
    product_name,
    category,
    brand,
    unit_price AS list_price
FROM RETAIL360_DB.SILVER.PRODUCTS;


-- 3. Create the sales fact table.
-- Grain: one row per order item.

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
FROM RETAIL360_DB.SILVER.ORDER_ITEMS i
JOIN RETAIL360_DB.SILVER.ORDERS o
    ON o.order_id = i.order_id;


-- Validate the fact-table transformation.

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
FROM RETAIL360_DB.SILVER.ORDER_ITEMS i
JOIN RETAIL360_DB.SILVER.ORDERS o
    ON o.order_id = i.order_id;


-- Inspect sample fact records.

SELECT *
FROM FACT_SALES
LIMIT 10;


-- Check fact rows, distinct orders, and net revenue.

SELECT
    COUNT(*) AS fact_rows,
    COUNT(DISTINCT order_id) AS orders,
    SUM(line_amount) AS net_revenue
FROM FACT_SALES;


-- 4. Star-schema query: revenue by product category and day.

SELECT
    p.category,
    d.day_name,
    COUNT(DISTINCT f.order_id) AS orders,
    SUM(f.quantity) AS units,
    SUM(f.line_amount) AS revenue
FROM FACT_SALES f
JOIN DIM_PRODUCT p
    ON p.product_id = f.product_id
JOIN DIM_DATE d
    ON d.date_key = f.date_key
WHERE f.status <> 'CANCELLED'
GROUP BY
    p.category,
    d.day_name
ORDER BY revenue DESC;


-- ============================================================
-- End of Chapter 06
-- ============================================================
