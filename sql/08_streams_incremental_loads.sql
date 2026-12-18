-- ============================================================
-- Retail360 | Chapter 08: Streams and Incremental Loads
-- Purpose:
--   Capture new Bronze records using Streams, incrementally
--   update Silver tables, maintain dimensions, and refresh
--   the Gold sales fact table.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.BRONZE;


-- 1. Create append-only streams on Bronze tables.
-- These streams track newly inserted rows.

CREATE OR REPLACE STREAM ORDERS_STREAM
    ON TABLE ORDERS APPEND_ONLY = TRUE;

CREATE OR REPLACE STREAM ORDER_ITEMS_STREAM
    ON TABLE ORDER_ITEMS APPEND_ONLY = TRUE;

CREATE OR REPLACE STREAM CUSTOMERS_STREAM
    ON TABLE CUSTOMERS APPEND_ONLY = TRUE;

CREATE OR REPLACE STREAM PRODUCTS_STREAM
    ON TABLE PRODUCTS APPEND_ONLY = TRUE;

CREATE OR REPLACE STREAM EVENTS_STREAM
    ON TABLE EVENTS APPEND_ONLY = TRUE;


-- Check whether the orders stream contains new data.

SELECT SYSTEM$STREAM_HAS_DATA(
    'RETAIL360_DB.BRONZE.ORDERS_STREAM'
) AS has_data;

SELECT COUNT(*) AS rows_in_stream
FROM ORDERS_STREAM;


-- 2. Inspect files available in the landing stage.

LIST @LANDING;


-- 3. Load newly arrived source files into Bronze.
-- Previously loaded files are normally skipped by COPY INTO.

COPY INTO CUSTOMERS
FROM @LANDING
PATTERN = '.*customers_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');

COPY INTO PRODUCTS
FROM @LANDING
PATTERN = '.*products_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');

COPY INTO ORDERS
FROM @LANDING
PATTERN = '.*orders_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
ON_ERROR = 'CONTINUE';

COPY INTO ORDER_ITEMS
FROM @LANDING
PATTERN = '.*order_items_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
ON_ERROR = 'CONTINUE';

COPY INTO EVENTS
FROM @LANDING
PATTERN = '.*events_.*[.]json'
FILE_FORMAT = (FORMAT_NAME = 'JSON_FF');


-- 4. Check how many new rows are waiting in each stream.

SELECT 'ORDERS_STREAM' AS stream_name, COUNT(*) AS new_rows
FROM ORDERS_STREAM

UNION ALL

SELECT 'ORDER_ITEMS_STREAM', COUNT(*)
FROM ORDER_ITEMS_STREAM

UNION ALL

SELECT 'CUSTOMERS_STREAM', COUNT(*)
FROM CUSTOMERS_STREAM

UNION ALL

SELECT 'PRODUCTS_STREAM', COUNT(*)
FROM PRODUCTS_STREAM

UNION ALL

SELECT 'EVENTS_STREAM', COUNT(*)
FROM EVENTS_STREAM;


-- Inspect new order records and stream metadata.

SELECT
    order_id,
    status,
    updated_at,
    METADATA$ACTION,
    METADATA$ISUPDATE
FROM ORDERS_STREAM
LIMIT 10;


-- Review new orders by status.

SELECT
    status,
    COUNT(*) AS rows_in_stream
FROM ORDERS_STREAM
GROUP BY status
ORDER BY rows_in_stream DESC;


-- 5. Merge new and changed orders into Silver.

MERGE INTO RETAIL360_DB.SILVER.ORDERS t
USING (
    SELECT
        order_id,
        customer_id,
        order_ts,
        order_ts::DATE AS order_date,
        status,
        payment_method,
        shipping_city,
        updated_at
    FROM ORDERS_STREAM
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY order_id
        ORDER BY updated_at DESC
    ) = 1
) s
ON t.order_id = s.order_id

WHEN MATCHED AND s.updated_at > t.updated_at THEN
    UPDATE SET
        status = s.status,
        updated_at = s.updated_at

WHEN NOT MATCHED THEN
    INSERT (
        order_id,
        customer_id,
        order_ts,
        order_date,
        status,
        payment_method,
        shipping_city,
        updated_at
    )
    VALUES (
        s.order_id,
        s.customer_id,
        s.order_ts,
        s.order_date,
        s.status,
        s.payment_method,
        s.shipping_city,
        s.updated_at
    );


-- 6. Reading a stream through DML advances its offset.

SELECT COUNT(*) AS rows_in_stream
FROM ORDERS_STREAM;


-- 7. Process the remaining Bronze streams into Silver.


-- 7.1 Incrementally merge customers.

MERGE INTO RETAIL360_DB.SILVER.CUSTOMERS t
USING (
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
    FROM CUSTOMERS_STREAM
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY customer_id
        ORDER BY updated_at DESC
    ) = 1
) s
ON t.customer_id = s.customer_id

WHEN MATCHED AND s.updated_at > t.updated_at THEN
    UPDATE SET
        email = s.email,
        email_domain = s.email_domain,
        phone = s.phone,
        city = s.city,
        state = s.state,
        updated_at = s.updated_at

WHEN NOT MATCHED THEN
    INSERT (
        customer_id,
        first_name,
        last_name,
        full_name,
        email,
        email_domain,
        phone,
        city,
        state,
        signup_date,
        updated_at
    )
    VALUES (
        s.customer_id,
        s.first_name,
        s.last_name,
        s.full_name,
        s.email,
        s.email_domain,
        s.phone,
        s.city,
        s.state,
        s.signup_date,
        s.updated_at
    );


-- 7.2 Incrementally merge products.

MERGE INTO RETAIL360_DB.SILVER.PRODUCTS t
USING PRODUCTS_STREAM s
ON t.product_id = s.product_id

WHEN MATCHED AND s.updated_at > t.updated_at THEN
    UPDATE SET
        unit_price = s.unit_price,
        updated_at = s.updated_at

WHEN NOT MATCHED THEN
    INSERT (
        product_id,
        product_name,
        category,
        brand,
        unit_price,
        updated_at
    )
    VALUES (
        s.product_id,
        s.product_name,
        s.category,
        s.brand,
        s.unit_price,
        s.updated_at
    );


-- 7.3 Insert new order items and calculate discounted amounts.

INSERT INTO RETAIL360_DB.SILVER.ORDER_ITEMS (
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_pct,
    line_amount
)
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
    )
FROM ORDER_ITEMS_STREAM;


-- 7.4 Insert new JSON events into the typed Silver table.

INSERT INTO RETAIL360_DB.SILVER.EVENTS (
    event_id,
    event_ts,
    event_type,
    session_id,
    page,
    customer_id,
    device_type,
    device_os,
    order_id
)
SELECT
    v:event_id::STRING,
    v:event_ts::TIMESTAMP_NTZ,
    v:event_type::STRING,
    v:session_id::STRING,
    v:page::STRING,
    v:user.customer_id::NUMBER,
    v:user.device.type::STRING,
    v:user.device.os::STRING,
    v:order_id::NUMBER
FROM EVENTS_STREAM;


-- Review Silver orders after incremental processing.

SELECT
    status,
    COUNT(*) AS orders
FROM RETAIL360_DB.SILVER.ORDERS
GROUP BY status
ORDER BY orders DESC;


-- 8. Update the Gold customer dimension using SCD Type 2.

USE SCHEMA RETAIL360_DB.GOLD;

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


-- Inspect customers with multiple historical versions.

SELECT
    customer_key,
    customer_id,
    full_name,
    city,
    valid_from,
    valid_to,
    is_current
FROM DIM_CUSTOMER
WHERE customer_id IN (
    SELECT customer_id
    FROM DIM_CUSTOMER
    GROUP BY customer_id
    HAVING COUNT(*) > 1
)
ORDER BY customer_id, valid_from
LIMIT 10;


-- 9. Update the Gold product dimension using SCD Type 1.
-- Existing product prices are overwritten.

MERGE INTO DIM_PRODUCT d
USING RETAIL360_DB.SILVER.PRODUCTS p
ON d.product_id = p.product_id

WHEN MATCHED AND d.list_price <> p.unit_price THEN
    UPDATE SET
        list_price = p.unit_price

WHEN NOT MATCHED THEN
    INSERT (
        product_id,
        product_name,
        category,
        brand,
        list_price
    )
    VALUES (
        p.product_id,
        p.product_name,
        p.category,
        p.brand,
        p.unit_price
    );


-- 10. Rebuild the Gold sales fact table using updated Silver data.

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


-- Compare daily orders and revenue.

SELECT
    d.full_date,
    COUNT(DISTINCT f.order_id) AS orders,
    SUM(f.line_amount) AS revenue
FROM FACT_SALES f
JOIN DIM_DATE d
    ON d.date_key = f.date_key
WHERE f.status <> 'CANCELLED'
GROUP BY d.full_date
ORDER BY d.full_date;


-- ============================================================
-- End of Chapter 08
-- ============================================================
