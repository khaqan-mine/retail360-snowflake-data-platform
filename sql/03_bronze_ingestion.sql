-- ============================================================
-- Retail360 | Chapter 03: Bronze Ingestion
-- Purpose:
--   Create raw Bronze tables, load CSV and JSON files,
--   handle rejected records, and inspect load results.
-- ============================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.BRONZE;


-- 1. Create raw tables matching the source file structures.

CREATE OR REPLACE TABLE CUSTOMERS (
    customer_id NUMBER,
    first_name STRING,
    last_name STRING,
    email STRING,
    phone STRING,
    city STRING,
    state STRING,
    signup_date DATE,
    updated_at TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE PRODUCTS (
    product_id NUMBER,
    product_name STRING,
    category STRING,
    brand STRING,
    unit_price NUMBER(10,2),
    updated_at TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE ORDERS (
    order_id NUMBER,
    customer_id NUMBER,
    order_ts TIMESTAMP_NTZ,
    status STRING,
    payment_method STRING,
    shipping_city STRING,
    updated_at TIMESTAMP_NTZ
);

CREATE OR REPLACE TABLE ORDER_ITEMS (
    order_item_id NUMBER,
    order_id NUMBER,
    product_id NUMBER,
    quantity NUMBER,
    unit_price NUMBER(10,2),
    discount_pct NUMBER
);

CREATE OR REPLACE TABLE EVENTS (
    v VARIANT
);


-- 2. Load customers and products.

COPY INTO CUSTOMERS
FROM @LANDING
PATTERN = '.*customers_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');

COPY INTO PRODUCTS
FROM @LANDING
PATTERN = '.*products_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');


-- 3. Load orders and continue when individual rows fail.

COPY INTO ORDERS
FROM @LANDING
PATTERN = '.*orders_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
ON_ERROR = 'CONTINUE';


-- 4. Inspect rejected order rows and error details.

SELECT *
FROM TABLE(VALIDATE(ORDERS, JOB_ID => '_last'));


-- 5. Run the orders load again.
-- Snowflake normally skips files it has already loaded.

COPY INTO ORDERS
FROM @LANDING
PATTERN = '.*orders_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
ON_ERROR = 'CONTINUE';


-- 6. Load order items and JSON events.

COPY INTO ORDER_ITEMS
FROM @LANDING
PATTERN = '.*order_items_.*[.]csv'
FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
ON_ERROR = 'CONTINUE';


-- Inspect rejected order-item rows from the preceding load.

SELECT *
FROM TABLE(VALIDATE(ORDER_ITEMS, JOB_ID => '_last'));


COPY INTO EVENTS
FROM @LANDING
PATTERN = '.*events_.*[.]json'
FILE_FORMAT = (FORMAT_NAME = 'JSON_FF');


-- 7. Inspect loaded JSON records.

SELECT *
FROM EVENTS
LIMIT 5;


-- 8. Review recent order load history.

SELECT
    file_name,
    table_name,
    status,
    row_count,
    row_parsed,
    error_count,
    first_error_message
FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(
    TABLE_NAME => 'ORDERS',
    START_TIME => DATEADD(HOUR, -1, CURRENT_TIMESTAMP())
));


-- 9. Check row counts across all Bronze tables.

SELECT 'CUSTOMERS' AS table_name, COUNT(*) AS row_count FROM CUSTOMERS
UNION ALL
SELECT 'PRODUCTS', COUNT(*) FROM PRODUCTS
UNION ALL
SELECT 'ORDERS', COUNT(*) FROM ORDERS
UNION ALL
SELECT 'ORDER_ITEMS', COUNT(*) FROM ORDER_ITEMS
UNION ALL
SELECT 'EVENTS', COUNT(*) FROM EVENTS;


-- 10. Inspect sample source records at specific file positions.

SELECT $1, $2, $3, $4, $5, $6
FROM @LANDING/order_items_20261101.csv
    (FILE_FORMAT => 'CSV_FF')
LIMIT 5 OFFSET 1500;

SELECT $1, $2, $3, $4, $5, $6, $7
FROM @LANDING/orders_20261101.csv
    (FILE_FORMAT => 'CSV_FF')
LIMIT 1 OFFSET 874;


-- ============================================================
-- End of Chapter 03
-- ============================================================
