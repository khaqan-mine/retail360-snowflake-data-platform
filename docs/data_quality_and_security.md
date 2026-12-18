# Data Quality and Security

Retail360 implements SQL-based data quality checks and role-based security controls to improve data reliability and protect sensitive customer information.

## 1. Data Quality

A centralized `DQ_CHECKS` view provides visibility into data quality issues across the platform.

The implemented checks cover:

| Check | Purpose |
|---|---|
| Orders without customers | Identifies orders with no matching customer. |
| Orders without items | Finds orders that have no associated order items. |
| Items without orders | Identifies orphan order-item records. |
| Items without products | Finds order items referencing missing products. |
| Duplicate orders | Detects duplicate order identifiers. |
| Invalid amounts | Identifies zero or negative sales amounts. |
| Future orders | Flags orders with future dates. |
| Invalid emails | Checks missing or incorrectly formatted email addresses. |
| Multiple current customers | Detects multiple active SCD Type 2 records for a customer. |
| Fact status mismatch | Identifies differences between fact and source order status. |

The view supports both complete check results and filtered results showing failed checks for investigation.

## 2. Role-Based Access Control

Two primary roles are configured:

- **DE_ROLE:** Engineering role responsible for data development and platform administration within its granted privileges.
- **ANALYST_ROLE:** Read-only access to selected Gold-layer tables for analytical use.

Access is controlled through Snowflake role grants and database, schema, warehouse, and table privileges.

## 3. Dynamic Data Masking

A masking policy named `EMAIL_MASK` is applied to the `email` column in `DIM_CUSTOMER`.

The policy allows `DE_ROLE` and `ACCOUNTADMIN` to view complete email addresses. Other roles receive masked email values.

Example:

| Role | Email visibility |
|---|---|
| DE_ROLE | Full email address |
| ACCOUNTADMIN | Full email address |
| ANALYST_ROLE | Masked email address |

This demonstrates column-level data protection without maintaining separate copies of customer data.

## 4. Implementation Scope

The current implementation demonstrates:

- SQL-based data quality monitoring.
- Role-based access management.
- Column-level dynamic masking.
- Separation of engineering and analytical access.

Production implementation would require additional monitoring, alerting, remediation workflows, policy testing, and future grants for newly created objects.