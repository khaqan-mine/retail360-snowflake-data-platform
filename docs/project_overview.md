# Retail360 — Project Overview

Retail360 is an end-to-end e-commerce data platform built on Snowflake, demonstrating modern data engineering practices through a complete data lifecycle — from raw ingestion to analytics-ready data.

## Technical Highlights

- **Architecture:** Medallion (Bronze, Silver, Gold)
- **Ingestion:** Snowflake Internal Stages, COPY INTO, CSV and JSON
- **Transformation:** SQL, VARIANT, FLATTEN, deduplication and data standardization
- **Data Modelling:** Star Schema, Fact and Dimension Tables
- **Change Management:** SCD Type 1 (Products) and SCD Type 2 (Customers)
- **Incremental Processing:** Snowflake Streams and MERGE
- **Orchestration:** Snowflake Tasks and dependency-based execution
- **Automated Transformation:** Dynamic Tables and target lag
- **Data Governance:** RBAC, grants and dynamic data masking
- **Data Quality:** SQL-based validation and integrity checks
- **Analytics:** Revenue, customer behaviour, product performance and conversion analysis

## Source Data

Five sample datasets: `customers.csv`, `products.csv`, `orders.csv`, `order_items.csv`, and `events.json`.

## Platform Design

**Source Files → Snowflake Internal Stage → Bronze → Silver → Gold → Business Analytics**

The implementation is organized into 12 SQL chapters, with supporting architecture diagrams, technical documentation, and execution evidence.

## Scope

A hands-on Snowflake engineering portfolio project focused on practical implementation of cloud data warehousing concepts. Production deployment would require additional operational and performance validation.