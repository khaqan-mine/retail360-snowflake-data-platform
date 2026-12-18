# Retail360 — Data Dictionary

This document describes the main source datasets and the core tables used in the Retail360 Snowflake data platform.

## 1. Source Datasets

| File | Description |
|---|---|
| `customers.csv` | Customer details, contact information, location, and signup date. |
| `products.csv` | Product names, categories, brands, and prices. |
| `orders.csv` | Order information, customer references, status, payment method, and timestamps. |
| `order_items.csv` | Individual products within each order, including quantity, price, and discount. |
| `events.json` | Website activity and customer interaction events in JSON format. |

## 2. Bronze Layer — Raw Tables

| Table | Main Columns | Description |
|---|---|---|
| `CUSTOMERS` | customer_id, first_name, last_name, email, phone, city, state, signup_date, updated_at | Raw customer records. |
| `PRODUCTS` | product_id, product_name, category, brand, unit_price, updated_at | Raw product records. |
| `ORDERS` | order_id, customer_id, order_ts, status, payment_method, shipping_city, updated_at | Raw order transactions. |
| `ORDER_ITEMS` | order_item_id, order_id, product_id, quantity, unit_price, discount_pct | Raw order line items. |
| `EVENTS` | v (VARIANT) | Raw semi-structured website events. |

## 3. Silver Layer — Cleansed Tables

| Table | Description |
|---|---|
| `CUSTOMERS` | Standardized customer records with cleaned names, emails, and derived attributes. |
| `PRODUCTS` | Deduplicated and standardized product records. |
| `ORDERS` | Deduplicated order records with transformed order dates. |
| `ORDER_ITEMS` | Cleaned order line items with calculated line amounts. |
| `EVENTS` | Structured event records extracted from raw JSON. |
| `EVENT_ITEMS` | Individual items extracted from nested event data. |

## 4. Gold Layer — Analytical Model

| Table | Main Columns | Description |
|---|---|---|
| `DIM_DATE` | date_key, full_date, year, quarter, month, month_name, day_name, is_weekend | Calendar dimension for time-based analysis. |
| `DIM_PRODUCT` | product_id, product_name, category, brand, list_price | Product dimension using SCD Type 1. |
| `DIM_CUSTOMER` | customer_key, customer_id, full_name, email, city, state, hash_diff, valid_from, valid_to, is_current | Customer dimension preserving historical changes using SCD Type 2. |
| `FACT_SALES` | order_item_id, order_id, date_key, customer_id, product_id, order_ts, status, payment_method, quantity, unit_price, discount_pct, line_amount | Sales fact table with one row per order item. |

## 5. Important Data Model Notes

- `FACT_SALES` grain: one row per order item.
- `line_amount` represents revenue after applying the discount.
- `DIM_PRODUCT` uses Type 1 updates, replacing previous attribute values.
- `DIM_CUSTOMER` uses Type 2 history, retaining previous customer versions.
- `customer_key` is the surrogate key in `DIM_CUSTOMER`; `customer_id` is the source business key.
- `EVENTS.v` stores semi-structured JSON in Snowflake's VARIANT data type.
- The Gold model supports sales, product, customer, payment, and website-event analysis.

