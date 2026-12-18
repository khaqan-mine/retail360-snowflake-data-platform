-- ============================================================
-- Retail360 | Chapter 05: Silver Transformations
-- Purpose:
--   Deduplicate Bronze records, clean customer and product
--   data, derive business columns, and compare row counts.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.SILVER;


-- 1. Check whether Bronze orders contain duplicates.

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders
FROM RETAIL360_DB.BRONZE.ORDERS;

SHOW TABLES IN SCHEMA RETAIL360_DB.SILVER;


-- 2. Inspect duplicated orders.

SELECT *
FROM RETAIL360_DB.BRONZE.ORDERS
QUALIFY COUNT(*) OVER (PARTITION BY order_id) > 1
ORDER BY order_id
LIMIT 6;


-- 3. Keep the latest version of each order.

CREATE OR REPLACE TABLE ORDERS AS
SELECT
    order_id,
    customer_id,
    order_ts,
    order_ts::DATE AS order_date,
    status,
    payment_method,
    shipping_city,
    updated_at
FROM RETAIL360_DB.BRONZE.ORDERS
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY order_id
    ORDER BY updated_at DESC
) = 1;


-- 4. Create clean order items and calculate line amounts
-- after applying discounts.

CREATE OR REPLACE TABLE ORDER_ITEMS AS
SELECT
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_pct,
    ROUND(
        quantity * unit_price * (1 - discount_pct / 100),
        2
    ) AS line_amount
FROM RETAIL360_DB.BRONZE.ORDER_ITEMS
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY order_item_id
    ORDER BY order_item_id
) = 1;

SELECT *
FROM ORDER_ITEMS
LIMIT 10;


-- 5. Clean customer data and derive additional attributes.

CREATE OR REPLACE TABLE CUSTOMERS AS
SELECT
    customer_id,
    first_name,
    last_name,
    first_name || ' ' || last_name AS full_name,
    LOWER(email) AS email,
    SPLIT_PART(email, '@', 2) AS email_domain,
    phone,
    city,
    state,
    signup_date,
    updated_at
FROM RETAIL360_DB.BRONZE.CUSTOMERS
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY customer_id
    ORDER BY updated_at DESC
) = 1;

SELECT *
FROM CUSTOMERS
LIMIT 10;


-- 6. Deduplicate product records.

CREATE OR REPLACE TABLE PRODUCTS AS
SELECT
    product_id,
    product_name,
    category,
    brand,
    unit_price,
    updated_at
FROM RETAIL360_DB.BRONZE.PRODUCTS
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY product_id
    ORDER BY updated_at DESC
) = 1;


-- 7. Compare Bronze and Silver row counts.

SELECT
    'ORDERS' AS table_name,
    (SELECT COUNT(*) FROM RETAIL360_DB.BRONZE.ORDERS) AS bronze_rows,
    (SELECT COUNT(*) FROM RETAIL360_DB.SILVER.ORDERS) AS silver_rows

UNION ALL

SELECT
    'ORDER_ITEMS',
    (SELECT COUNT(*) FROM RETAIL360_DB.BRONZE.ORDER_ITEMS),
    (SELECT COUNT(*) FROM RETAIL360_DB.SILVER.ORDER_ITEMS)

UNION ALL

SELECT
    'CUSTOMERS',
    (SELECT COUNT(*) FROM RETAIL360_DB.BRONZE.CUSTOMERS),
    (SELECT COUNT(*) FROM RETAIL360_DB.SILVER.CUSTOMERS)

UNION ALL

SELECT
    'PRODUCTS',
    (SELECT COUNT(*) FROM RETAIL360_DB.BRONZE.PRODUCTS),
    (SELECT COUNT(*) FROM RETAIL360_DB.SILVER.PRODUCTS);


-- ============================================================
-- End of Chapter 05
-- ============================================================
