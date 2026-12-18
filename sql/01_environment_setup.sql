-- ============================================================
-- Retail360 | Chapter 01: Environment Setup
-- Purpose:
--   Configure the Snowflake environment, access roles,
--   compute resources, cost controls and database layers.
-- ============================================================

-- 1. Administrative setup
-- ACCOUNTADMIN is used only for account-level configuration.

USE ROLE ACCOUNTADMIN;

-- Create a dedicated Data Engineering role.
CREATE ROLE IF NOT EXISTS DE_ROLE;

-- Allow SYSADMIN to inherit the Data Engineering role.
GRANT ROLE DE_ROLE TO ROLE SYSADMIN;

-- Grant the role to the current user.
SET my_user = CURRENT_USER();

GRANT ROLE DE_ROLE TO USER IDENTIFIER($my_user);


-- 2. Compute configuration
-- Use an X-Small warehouse with automatic suspension
-- after 60 seconds of inactivity.

CREATE WAREHOUSE IF NOT EXISTS RETAIL360_WH
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE;


-- 3. Cost management
-- Set a monthly resource monitor quota of 10 credits.
-- Notify at 80% and suspend the warehouse at 100%.

CREATE OR REPLACE RESOURCE MONITOR RETAIL360_RM
    WITH CREDIT_QUOTA = 10
    FREQUENCY = MONTHLY
    START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 80 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE RETAIL360_WH
    SET RESOURCE_MONITOR = RETAIL360_RM;


-- 4. Grant required privileges to DE_ROLE.

GRANT USAGE, OPERATE
    ON WAREHOUSE RETAIL360_WH
    TO ROLE DE_ROLE;

GRANT CREATE DATABASE
    ON ACCOUNT
    TO ROLE DE_ROLE;

GRANT EXECUTE TASK
    ON ACCOUNT
    TO ROLE DE_ROLE;


-- 5. Switch to the Data Engineering role.

USE ROLE DE_ROLE;

USE WAREHOUSE RETAIL360_WH;


-- 6. Create the project database.

CREATE DATABASE IF NOT EXISTS RETAIL360_DB;


-- 7. Create the Medallion Architecture layers.

CREATE SCHEMA IF NOT EXISTS RETAIL360_DB.BRONZE;

CREATE SCHEMA IF NOT EXISTS RETAIL360_DB.SILVER;

CREATE SCHEMA IF NOT EXISTS RETAIL360_DB.GOLD;


-- 8. Verify the database schemas.

SHOW SCHEMAS IN DATABASE RETAIL360_DB;

-- ============================================================
-- End of Chapter 01
-- ============================================================
