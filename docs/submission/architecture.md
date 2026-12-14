# Technical Architecture

## 1. Architecture Overview

The Retail Data Engineering and Analytics Platform follows a layered data warehouse architecture. It integrates retail data from a Supabase PostgreSQL database, processes the data using Python and dbt, and stores the transformed datasets in a local PostgreSQL data warehouse for analytical consumption.

## 2. Source Data Layer

The source system is a Supabase-hosted PostgreSQL database.

The source schema is named `shop` and contains seven tables:

- customers
- addresses
- categories
- products
- orders
- order_items
- payments

The source database is accessed through Python using the supplied database credentials. The source is treated as read-only.

## 3. Data Ingestion Layer

Python is responsible for extracting data from Supabase and loading it into the local PostgreSQL warehouse.

The ingestion process includes:

- Initial data extraction.
- Incremental data extraction.
- Five-minute lookback processing.
- Upsert operations to handle existing records.
- Watermark tracking.
- Database connection management.

The ingestion process is designed to support repeatable data loading while minimizing unnecessary reprocessing.

## 4. Data Warehouse Layer

The local PostgreSQL database is named `retail_dw`.

The warehouse is organized into four schemas:

| Schema | Responsibility |
|---|---|
| staging | Stores raw ingested source datasets |
| transform | Contains dbt staging transformations |
| analytics | Contains dimensional and fact models |
| ops | Stores pipeline execution and monitoring records |

## 5. Data Transformation and Modelling

dbt is used to transform source-aligned staging datasets into structured analytical models.

Seven staging models were developed:

- stg_customers
- stg_addresses
- stg_categories
- stg_products
- stg_orders
- stg_order_items
- stg_payments

The analytics layer follows a star-schema design consisting of three dimension tables:

- dim_customer
- dim_product
- dim_date

And two fact tables:

- fact_order_items
- fact_payments

The fact tables connect to the relevant dimensions through warehouse keys and support analytical queries across customers, products, dates, orders, and payments.

## 6. Pipeline Orchestration

A Python orchestration script coordinates the end-to-end pipeline execution.

The pipeline executes the following stages:

1. Source data ingestion.
2. dbt staging transformations.
3. Dimension table refresh.
4. Restoration of analytical foreign-key constraints.
5. Incremental fact table processing.
6. Automated dbt testing.

The orchestration script also captures execution logs and handles failed pipeline steps.

## 7. Pipeline Monitoring

Pipeline monitoring is implemented using two PostgreSQL tables:

- ops.pipeline_runs
- ops.pipeline_step_runs

The first records pipeline-level execution information, while the second records the status and execution details of individual pipeline steps.

This provides visibility into successful and failed pipeline executions.

## 8. Incremental Processing Strategy

Incremental processing is implemented for the order-item and payment fact models using dbt incremental materialization, PostgreSQL MERGE operations, and unique source keys.

A five-minute lookback window is used to reprocess recently updated records and reduce the risk of missing updates around processing boundaries.

This is an overlap-based incremental strategy rather than complete change-data capture. Hard deletes and updates outside the lookback window are not automatically guaranteed to be detected.

## 9. Analytics and Reporting Layer

The analytics schema provides structured datasets for SQL-based business analysis.

The project includes analytical queries covering:

- Monthly revenue performance.
- Product performance by category.
- Customer lifetime value and segmentation.
- Payment method performance.
- New versus returning customer behaviour.

Power BI Desktop has been connected to the PostgreSQL analytical layer, and the five analytical tables have been imported.

Interactive dashboard development is planned as a subsequent phase.