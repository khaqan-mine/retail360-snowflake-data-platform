# Retail360 — End-to-End Snowflake Data Engineering & Analytics Platform

Retail360 is an end-to-end data engineering project built on Snowflake. It demonstrates how raw e-commerce data can be ingested, transformed, modelled, secured, and prepared for business analytics.

The project uses sample retail datasets to demonstrate practical data engineering concepts and modern cloud data warehousing capabilities.

## Project Objectives

- Build a structured data platform using Snowflake.
- Ingest CSV and semi-structured JSON data.
- Transform raw data into analytics-ready datasets.
- Implement incremental data processing.
- Implement SCD Type 1 and Type 2 for dimension management.
- Automate pipelines using Snowflake Streams and Tasks.
- Explore automated transformations using Dynamic Tables.
- Implement data quality checks and column-level data masking.
- Develop business-focused analytical queries.

## Architecture Overview

The platform follows the Medallion Architecture:

| Layer | Purpose |
|---|---|
| Bronze | Stores raw data ingested from source files. |
| Silver | Cleans, standardizes, deduplicates, and transforms data. |
| Gold | Contains dimensional models and analytics-ready datasets. |

### Data Flow

Source Files → Snowflake Internal Stage → Bronze → Silver → Gold → Business Analytics

## Technology Stack

- **Cloud Data Warehouse:** Snowflake
- **Languages:** SQL
- **Data Formats:** CSV, JSON
- **Data Processing:** Snowflake SQL
- **Incremental Processing:** Snowflake Streams
- **Orchestration:** Snowflake Tasks
- **Automated Transformations:** Dynamic Tables
- **Data Modelling:** Star Schema, Fact and Dimension Tables
- **Historical Data Management:** SCD Type 1 and SCD Type 2
- **Data Governance:** Roles, Grants, and Dynamic Data Masking
- **Data Quality:** SQL-based validation checks

## Key Implementations

### 1. Data Ingestion
- Created reusable CSV and JSON file formats.
- Configured an internal Snowflake stage.
- Loaded source datasets into Bronze tables using COPY INTO.
- Reviewed ingestion history and file-level metadata.

### 2. Data Transformation
- Extracted attributes from semi-structured JSON data.
- Used FLATTEN to process nested arrays.
- Standardized customer and product records.
- Identified and handled duplicate records.
- Created Silver-layer datasets for downstream processing.

### 3. Dimensional Modelling
- Designed a Gold-layer star schema.
- Created date and product dimensions.
- Built a sales fact table at order-item level.
- Implemented SCD Type 1 for DIM_PRODUCT to overwrite changed product attributes.
- Implemented SCD Type 2 for DIM_CUSTOMER to preserve historical customer changes.

### 4. Incremental Processing and Automation
- Created Snowflake Streams to capture new records.
- Implemented incremental Bronze-to-Silver processing.
- Built task dependencies for pipeline orchestration.
- Explored Dynamic Tables with target-lag-based refresh objectives.

### 5. Data Quality and Security
- Developed SQL-based data quality checks.
- Created dedicated engineering and analyst roles.
- Applied column-level masking to customer email addresses.
- Configured warehouse resource monitoring.

### 6. Business Analytics
- Daily revenue analysis.
- Revenue contribution by product category.
- Top customer analysis.
- Payment method and cancellation analysis.
- Website conversion analysis.
- Repeat customer analysis.

## Repository Structure

```text
retail360-snowflake-data-platform/
├── README.md
├── LICENSE
├── .gitignore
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
├── architecture/
├── data/
│   ├── source/
│   └── data_dictionary.md
├── docs/
└── evidence/
    ├── screenshots/
    └── execution_results/
```

## SQL Execution Order

Execute the scripts in the following order:

1. `01_environment_setup.sql`
2. `02_stages_and_file_formats.sql`
3. `03_bronze_ingestion.sql`
4. `04_semi_structured_data.sql`
5. `05_silver_transformations.sql`
6. `06_gold_dimensional_model.sql`
7. `07_scd_type_2.sql`
8. `08_streams_incremental_loads.sql`
9. `09_task_orchestration.sql`
10. `10_dynamic_tables.sql`
11. `11_data_quality_security.sql`
12. `12_business_analytics.sql`

Some chapters demonstrate alternative processing approaches. Review their comments and prerequisites before execution, especially where objects are recreated or streams are consumed.

## Important Notes

- This is a learning and portfolio project using sample retail data.
- SQL scripts demonstrate implementation patterns; production readiness requires further testing, operational monitoring, and workload-specific optimization.
- Snowflake Tasks and Dynamic Tables demonstrate different native automation capabilities.
- Source datasets should only be redistributed after checking their original licensing and usage terms.
- Never commit Snowflake credentials, passwords, private keys, or other secrets.

## Project Status

The 12 core SQL implementation scripts, supporting documentation,
architecture diagrams, data dictionary, and Snowflake execution
evidence have been added to the repository.

The project demonstrates an end-to-end Snowflake data engineering
workflow, from raw data ingestion to business analytics.

The 12 core SQL implementation scripts have been created. Supporting documentation, architecture diagrams, data dictionary, and execution evidence are being prepared.

## Author

**Khaqan Azam**

Data Engineer | Data Platforms | Data Architecture & Analytics
