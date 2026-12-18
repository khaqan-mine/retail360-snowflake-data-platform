-- =========================================================
-- Chapter 12: Serve the business
-- =========================================================

USE ROLE DE_ROLE;
USE WAREHOUSE RETAIL360_WH;
USE SCHEMA RETAIL360_DB.GOLD;

-- 1. Daily revenue and change from the previous day

WITH DAILY_REVENUE AS (
    SELECT d.full_date,
           d.day_name,
           COUNT(DISTINCT f.order_id) AS orders,
           SUM(f.line_amount) AS revenue
    FROM FACT_SALES f
    JOIN DIM_DATE d ON d.date_key = f.date_key
    WHERE f.status <> 'CANCELLED'
    GROUP BY d.full_date, d.day_name
)
SELECT full_date,
       day_name,
       orders,
       revenue,
       ROUND(revenue / NULLIF(orders, 0), 2) AS avg_order_value,
       ROUND(
           (revenue - LAG(revenue) OVER (ORDER BY full_date)) * 100
           / NULLIF(LAG(revenue) OVER (ORDER BY full_date), 0),
           1
       ) AS change_pct
FROM DAILY_REVENUE
ORDER BY full_date;


-- 2. Which product categories generate the most revenue?

SELECT p.category,
       SUM(f.line_amount) AS revenue,
       ROUND(RATIO_TO_REPORT(SUM(f.line_amount)) OVER () * 100, 1) AS share_pct
FROM FACT_SALES f
JOIN DIM_PRODUCT p ON p.product_id = f.product_id
WHERE f.status <> 'CANCELLED'
GROUP BY p.category
ORDER BY revenue DESC;


-- 3. Top 5 customers, with their current city

SELECT c.full_name,
       c.city,
       COUNT(DISTINCT f.order_id) AS orders,
       SUM(f.line_amount) AS revenue
FROM FACT_SALES f
JOIN DIM_CUSTOMER c
    ON c.customer_id = f.customer_id
   AND c.is_current = TRUE
WHERE f.status <> 'CANCELLED'
GROUP BY c.full_name, c.city
ORDER BY revenue DESC
LIMIT 5;


-- 4. Payment methods: order share and cancellation rate

WITH PAYMENT_SUMMARY AS (
    SELECT payment_method,
           COUNT(DISTINCT order_id) AS orders,
           COUNT(DISTINCT IFF(status = 'CANCELLED', order_id, NULL)) AS cancelled_orders
    FROM FACT_SALES
    GROUP BY payment_method
)
SELECT payment_method,
       orders,
       ROUND(orders * 100.0 / NULLIF(SUM(orders) OVER (), 0), 1) AS order_share_pct,
       ROUND(cancelled_orders * 100.0 / NULLIF(orders, 0), 1) AS cancel_pct
FROM PAYMENT_SUMMARY
ORDER BY orders DESC;


-- 5. Website conversion per day, from the clickstream

WITH DAILY_SESSIONS AS (
    SELECT event_ts::DATE AS event_date,
           COUNT(DISTINCT session_id) AS sessions,
           COUNT(DISTINCT IFF(event_type = 'purchase', session_id, NULL)) AS purchase_sessions
    FROM SILVER.EVENTS
    GROUP BY event_date
)
SELECT event_date,
       sessions,
       purchase_sessions,
       ROUND(purchase_sessions * 100.0 / NULLIF(sessions, 0), 1) AS conversion_pct
FROM DAILY_SESSIONS
ORDER BY event_date;


-- 6. How many customers returned on another day?

WITH CUSTOMER_ACTIVITY AS (
    SELECT customer_id,
           COUNT(DISTINCT date_key) AS active_days
    FROM FACT_SALES
    WHERE status <> 'CANCELLED'
    GROUP BY customer_id
)
SELECT COUNT(*) AS customers,
       COUNT_IF(active_days > 1) AS repeat_customers,
       ROUND(
           COUNT_IF(active_days > 1) * 100.0 / NULLIF(COUNT(*), 0),
           1
       ) AS repeat_pct
FROM CUSTOMER_ACTIVITY;


-- End of Chapter 12
