# Retail360 — End-to-End Snowflake Data Engineering Platform

**Building an end-to-end cloud data platform for retail analytics using Snowflake SQL.**

Retail360 demonstrates how raw e-commerce data can be ingested, transformed, modelled, secured, and converted into business-ready insights using Snowflake.

![Snowflake](https://img.shields.io/badge/Cloud-Snowflake-29B5E8?logo=snowflake&logoColor=white)
![SQL](https://img.shields.io/badge/Language-SQL-blue)
![Architecture](https://img.shields.io/badge/Architecture-Medallion-orange)
![Data Engineering](https://img.shields.io/badge/Focus-Data%20Engineering-green)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

---

## Project Overview

Retail360 is an e-commerce data engineering project built to demonstrate practical cloud data warehousing concepts and modern data engineering patterns.

The platform processes five source datasets:

- Customers
- Products
- Orders
- Order Items
- Website Events (JSON)

The implementation covers the complete data lifecycle, from raw data ingestion to dimensional modelling, incremental processing, data quality, security, and business analytics.

## Architecture

The platform follows the **Medallion Architecture**, organizing data into three layers.

```mermaid
flowchart TD
    A["Source Files<br/>CSV and JSON"]
    B["Snowflake Internal Stage"]
    C["BRONZE<br/>Raw Data"]
    D["SILVER<br/>Cleansed and Standardized"]
    E["GOLD<br/>Dimensional Model"]
    F["Business Analytics"]

    A --> B --> C --> D --> E --> F

    G["Snowflake Streams"] -.-> D
    H["Snowflake Tasks"] --> D
    H --> E
    I["Dynamic Tables"] --> E
```

| Layer | Responsibility |
|---|---|
| Bronze | Stores raw source data ingested from CSV and JSON files. |
| Silver | Cleans, standardizes, deduplicates, and transforms records. |
| Gold | Provides fact and dimension tables for analytical workloads. |

## Technology Stack

| Area | Technologies |
|---|---|
| Cloud Data Warehouse | Snowflake |
| Query Language | SQL |
| Source Formats | CSV, JSON |
| Data Ingestion | Internal Stages, COPY INTO |
| Transformations | SQL, VARIANT, FLATTEN, MERGE |
| Data Modelling | Star Schema, Fact and Dimension Tables |
| Historical Processing | SCD Type 1 and SCD Type 2 |
| Incremental Processing | Snowflake Streams |
| Orchestration | Snowflake Tasks |
| Automated Refresh | Dynamic Tables |
| Security | RBAC, Grants, Dynamic Data Masking |
| Data Quality | SQL-based validation checks |

## Key Engineering Implementations

### 1. Data Ingestion
- Configured reusable CSV and JSON file formats.
- Created a Snowflake internal stage.
- Loaded source datasets into Bronze tables using COPY INTO.
- Reviewed ingestion history and file-level metadata.

### 2. Data Transformation
- Processed semi-structured JSON using VARIANT.
- Extracted nested attributes and arrays using FLATTEN.
- Standardized customer, product, and order records.
- Applied deduplication and transformation logic.
- Created Silver-layer datasets.

### 3. Dimensional Modelling
- Designed a Gold-layer star schema.
- Created date and product dimensions.
- Built FACT_SALES at order-item grain.
- Implemented SCD Type 1 for product attributes.
- Implemented SCD Type 2 to preserve customer history.

### 4. Incremental Processing and Automation
- Created Snowflake Streams for change tracking.
- Implemented incremental processing using MERGE.
- Built dependent Snowflake Tasks for orchestration.
- Explored Dynamic Tables with target-lag-based refresh objectives.

### 5. Data Quality and Security
- Developed SQL-based data quality checks.
- Created engineering and analyst roles.
- Implemented column-level email masking.
- Configured warehouse resource monitoring.

### 6. Business Analytics
The Gold layer supports analytical queries covering:

- Daily sales and revenue trends.
- Revenue contribution by product category.
- Top customers by purchase revenue.
- Payment methods and cancellation analysis.
- Website conversion analysis.
- Repeat customer analysis.

---

## Execution Evidence

The following screenshots demonstrate selected operations and outputs from the Snowflake environment.

### Bronze Ingestion

![Bronze ingestion results](evidence/screenshots/01_bronze_ingestion_row_counts.png)

### Medallion Data Flow

![Medallion data flow results](evidence/screenshots/02_end_to_end_medallion_data_flow.png)

### SCD Type 2 — Customer History

![SCD Type 2 results](evidence/screenshots/03_scd_type_2_customer_history.png)

### Snowflake Task Execution

![Task execution history](evidence/screenshots/04_snowflake_task_execution_history.png)

### Streams and Dynamic Tables

![Streams and Dynamic Tables](evidence/screenshots/06_streams_tables.png)

### Business Analytics

![Daily sales analytics](evidence/screenshots/07_business_analytics_daily_sales.png)

### Data Quality and Security

- [View Data Quality Evidence](evidence/screenshots/05_data_quality_and_business_analytics.png)
- [View Analyst Email Masking Evidence](evidence/screenshots/08_analyst_email_masking.png)

---

## Repository Structure

```text
retail360-snowflake-data-platform/
│
├── README.md
├── LICENSE
├── .gitignore
│
├── sql/
│   ├── 01_environment_setup.sql
│   ├── 02_stages_and_file_formats.sql
│   ├── 03_bronze_ingestion.sql
│   ├── 04_semi_structured_data.sql
│   ├── 05_silver_transformations.sql
│   ├── 06_gold_dimensional_model.sql
│   ├── 07_scd_type_2.sql
│   ├── 08_streams_incremental_loads.sql
│   ├── 09_task_orchestration.sql
│   ├── 10_dynamic_tables.sql
│   ├── 11_data_quality_security.sql
│   └── 12_business_analytics.sql
│
├── architecture/
│   ├── architecture.md
│   ├── architecture-diagram.png
│   └── data-flow-diagram.png
│
├── data/
│   └── data_dictionary.md
│
├── docs/
│   ├── project_overview.md
│   ├── implementation_guide.md
│   ├── data_quality_and_security.md
│   └── business_insights.md
│
└── evidence/
    ├── screenshots/
    └── execution_results/
```

## SQL Execution Guide

Execute the SQL chapters in sequence:

| Chapter | Implementation |
|---|---|
| 01 | Environment Setup |
| 02 | Stages and File Formats |
| 03 | Bronze Ingestion |
| 04 | Semi-Structured Data |
| 05 | Silver Transformations |
| 06 | Gold Dimensional Model |
| 07 | SCD Type 2 |
| 08 | Streams and Incremental Loads |
| 09 | Task Orchestration |
| 10 | Dynamic Tables |
| 11 | Data Quality and Security |
| 12 | Business Analytics |

See the [Implementation Guide](docs/implementation_guide.md) for execution details and prerequisites.

## Documentation

- [Project Overview](docs/project_overview.md)
- [Implementation Guide](docs/implementation_guide.md)
- [Data Dictionary](data/data_dictionary.md)
- [Architecture Documentation](architecture/architecture.md)
- [Data Quality and Security](docs/data_quality_and_security.md)
- [Business Insights](docs/business_insights.md)

## Project Status

The repository includes 12 core SQL implementation scripts, architecture documentation, a data dictionary, implementation guides, and selected Snowflake execution screenshots.

The project demonstrates an end-to-end Snowflake data engineering workflow, from raw data ingestion to business analytics.

## Author

**Khaqan Azam**

Data Engineer | Data Platforms | Data Architecture & Analytics

[GitHub](https://github.com/khaqan-mine) · [LinkedIn](https://www.linkedin.com/in/khaqanazam/)
