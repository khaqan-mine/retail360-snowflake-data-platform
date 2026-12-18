# Retail360 — Architecture

## Architecture Diagram

```mermaid
flowchart TD
    A["Source Data<br/>Customers, Products, Orders,<br/>Order Items and Events"]
    B["Snowflake Internal Stage<br/>CSV and JSON"]
    C["BRONZE<br/>Raw Data"]
    D["SILVER<br/>Cleansed and Transformed Data"]
    E["GOLD<br/>Fact and Dimension Tables"]
    F["Business Analytics<br/>SQL Reporting"]

    A --> B --> C --> D --> E --> F

    G["Snowflake Streams<br/>Change Tracking"] -.-> D
    H["Snowflake Tasks<br/>SQL Orchestration"] --> D
    H --> E
    I["Dynamic Tables<br/>Automated Refresh"] --> E
```

## Gold Data Model

- `DIM_DATE` — Calendar dimension
- `DIM_PRODUCT` — Product dimension (SCD Type 1)
- `DIM_CUSTOMER` — Customer dimension (SCD Type 2)
- `FACT_SALES` — Sales fact table (one row per order item)

## Processing and Orchestration

- **COPY INTO:** Loads staged CSV and JSON data into Bronze.
- **SQL transformations:** Cleans and standardizes data in Silver.
- **Streams:** Track changes in source tables for incremental processing.
- **Tasks:** Orchestrate dependent SQL processing steps.
- **Dynamic Tables:** Maintain derived datasets based on target freshness lag.
- **Gold:** Provides the dimensional model for business analytics.
