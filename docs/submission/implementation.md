# Project Implementation

## 1. Introduction

This document describes the technical implementation of the End-to-End Retail Data Engineering and Analytics Platform.

The project was implemented through a series of development stages covering source database connectivity, data ingestion, data warehousing, transformation, dimensional modelling, incremental processing, pipeline orchestration, and data quality validation.

## 2. Development Environment and Tools

The following technologies and tools were used:

| Technology | Implementation |
|---|---|
| Python | Data extraction, ingestion, profiling, and orchestration |
| PostgreSQL | Source connectivity and local data warehouse |
| Supabase | Hosted source database |
| SQL | Data validation, modelling, and analytical queries |
| dbt | Staging transformations, dimensional modelling, and testing |
| Git and GitHub | Version control and project collaboration |
| Power BI Desktop | Connection to the analytical warehouse |

Development was performed in a Windows environment using Git Bash and Visual Studio Code.

## 3. Source Database Connection

The source database was hosted on Supabase using PostgreSQL.

A Python connection layer was implemented to establish connectivity between the source database and the local warehouse.

The source schema, shop, contained seven tables:

- customers
- addresses
- categories
- products
- orders
- order_items
- payments

Connection credentials were managed through environment variables rather than hardcoded into application scripts.

The source database was accessed without modifying its original records.

## 4. Data Profiling and Assessment

Python scripts were developed to profile the source datasets and assess their quality.

The profiling process examined:

- Table availability.
- Record counts.
- Column structures.
- Data completeness.
- Key fields.
- Referential relationships.

The initial source profile identified 7,565 records across the seven source tables.

The data quality assessment also identified zero orphan records in the tested source relationships.

Profiling outputs were documented in the project documentation folder.

## 5. Python Data Ingestion

A Python ingestion module was implemented to transfer source data into the local PostgreSQL warehouse.

The ingestion process supports:

- Initial data loading.
- Incremental data loading.
- Upsert operations.
- Watermark management.
- Database connection handling.

The initial ingestion populated the warehouse staging tables with the source datasets.

Incremental processing was subsequently introduced to support the retrieval and loading of recently updated records.

## 6. PostgreSQL Data Warehouse Development

A local PostgreSQL database named retail_dw was established as the project warehouse.

Four schemas were used to organize the data and operational records:

- staging
- transform
- analytics
- ops

The staging schema stores the ingested source datasets.

The transform schema contains cleaned and standardized dbt staging models.

The analytics schema contains the dimensional and fact tables.

The ops schema stores pipeline execution and monitoring information.

## 7. dbt Transformation Development

dbt was introduced to manage SQL-based transformations and analytical modelling.

Seven staging models were developed:

- stg_customers
- stg_addresses
- stg_categories
- stg_products
- stg_orders
- stg_order_items
- stg_payments

These models provide standardized representations of the source datasets.

The project also includes automated tests covering uniqueness, non-null requirements, relationships, financial calculations, reconciliation, date continuity, and other model-specific quality checks.

## 8. Dimensional Modelling and Star Schema

The analytical warehouse was designed using a star-schema approach.

Three dimension tables were developed:

### 8.1 Customer Dimension

The dim_customer table stores customer attributes and provides a consistent customer reference for analytical reporting.

### 8.2 Product Dimension

The dim_product table stores product details, category information, pricing, and related product attributes.

### 8.3 Date Dimension

The dim_date table provides calendar attributes for time-based analysis, including year, quarter, month, day, and weekend indicators.

Two fact tables were developed:

### 8.4 Order Item Fact

The fact_order_items table stores transactional order-item records.

It includes quantities, unit prices, discounts, gross line amounts, net line amounts, estimated costs, and estimated gross profit where cost information is available.

### 8.5 Payment Fact

The fact_payments table stores payment transaction records, including payment methods, payment statuses, transaction amounts, and payment event dates.

The fact tables are connected to the relevant dimensions using warehouse keys and foreign-key constraints.

## 9. Incremental Processing

Incremental processing was implemented for the order-item and payment fact models.

The dbt models use incremental materialization, PostgreSQL MERGE operations, and unique source identifiers.

A five-minute lookback window allows recently updated records to be reprocessed.

Controlled update and restoration tests were performed to verify that changes could be reflected in the analytical fact tables without introducing duplicate records.

## 10. Pipeline Orchestration

A Python pipeline controller was developed to coordinate the major processing stages.

The controller executes:

1. Python data ingestion.
2. dbt staging transformations.
3. Dimension table refresh.
4. Restoration of analytical foreign-key constraints.
5. Incremental fact processing.
6. Automated dbt testing.

This provides a repeatable execution workflow for the data platform.

## 11. Pipeline Monitoring

Operational monitoring was implemented using two PostgreSQL tables:

- ops.pipeline_runs
- ops.pipeline_step_runs

These tables record pipeline execution information and individual processing-step statuses.

A controlled failure test was also implemented to assess failure recording and monitoring behaviour.

Pipeline logs are maintained to support troubleshooting and execution review.

## 12. SQL Business Analysis

SQL analytical queries were developed to demonstrate how the warehouse can support business decision-making.

The analyses cover:

- Monthly net revenue and month-over-month growth.
- Top-performing products by category.
- Customer lifetime value and segmentation.
- Payment method performance.
- New versus returning customer behaviour.

These queries demonstrate the analytical value of the dimensional warehouse.

## 13. Power BI Integration

Power BI Desktop was connected to the local PostgreSQL warehouse using Import mode.

The following five analytical tables were imported:

- dim_customer
- dim_product
- dim_date
- fact_order_items
- fact_payments

The imported analytical model provides the foundation for future dashboard development.

Interactive dashboard development is outside the current completed implementation scope.

## 14. Implementation Outcome

The project produced an integrated data engineering workflow covering source extraction, ingestion, transformation, dimensional modelling, incremental processing, orchestration, monitoring, and data quality testing.

The resulting analytical warehouse provides a structured foundation for retail reporting and business intelligence.