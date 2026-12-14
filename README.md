# Online Retail Data Engineering & Analytics Platform

An end-to-end retail data engineering project that extracts data from a cloud-hosted PostgreSQL source, processes and transforms it through a structured warehouse architecture, and prepares reliable analytical datasets for business intelligence and decision-making.

## Project Overview

This project demonstrates the development of a retail data platform using Python, PostgreSQL, SQL, and dbt.

The platform integrates retail data from Supabase into a local PostgreSQL data warehouse, applies data quality checks and transformations, builds a dimensional data model, and supports analytical reporting.

The project also implements incremental data processing, pipeline orchestration, execution monitoring, and failure testing.

## Project Objectives

- Build an end-to-end data ingestion pipeline.
- Extract data from a cloud PostgreSQL database.
- Develop a structured local data warehouse.
- Implement data cleaning and transformation using dbt.
- Design a dimensional model using a star schema.
- Support incremental processing and repeatable pipeline execution.
- Implement pipeline monitoring and failure handling.
- Produce reliable datasets for business analysis and BI reporting.

## Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data extraction, ingestion, and orchestration |
| PostgreSQL | Source database and local data warehouse |
| Supabase | Cloud-hosted source database |
| SQL | Data profiling, transformation, and analysis |
| dbt Core | Data transformation, testing, and modelling |
| SQLAlchemy | Database connectivity |
| Pandas | Data processing |
| Git & GitHub | Version control and project collaboration |
| Power BI | Business intelligence connectivity and reporting preparation |

## Source Data

The source database contains seven retail tables:

| Source Table | Records |
|---|---:|
| customers | 310 |
| addresses | 465 |
| categories | 8 |
| products | 48 |
| orders | 1,500 |
| order_items | 3,651 |
| payments | 1,583 |
| **Total** | **7,565** |

Source schema: `shop`

## Data Warehouse Architecture

The local PostgreSQL warehouse is named `retail_dw`.

It uses four main schemas:

| Schema | Responsibility |
|---|---|
| `staging` | Raw ingested source data |
| `transform` | Cleaned and transformed dbt models |
| `analytics` | Business-ready dimensional models |
| `ops` | Pipeline execution and monitoring records |

### Dimensional Model

The analytics layer contains three dimension tables and two fact tables.

**Dimension tables**
- `dim_customer`
- `dim_product`
- `dim_date`

**Fact tables**
- `fact_order_items`
- `fact_payments`

The star schema supports customer, product, sales, order-item, and payment analysis.

## Pipeline Processing

The pipeline follows this general execution sequence:

1. Connect to the Supabase source database.
2. Extract and ingest source records into PostgreSQL staging tables.
3. Execute dbt staging transformations.
4. Refresh dimension models.
5. Process incremental fact models.
6. Execute dbt data quality tests.
7. Record pipeline and step execution details in monitoring tables.

Incremental fact processing uses a five-minute lookback window and upsert logic to capture eligible changes.

## Data Quality and Testing

The project includes:

- Source data profiling.
- Referential integrity assessment.
- dbt model tests.
- Incremental update and restoration tests.
- Pipeline repeatability checks.
- Controlled pipeline failure testing.
- Execution monitoring.

**Latest recorded dbt test results:** 63 passed, 0 failed, 0 warnings, and 0 skipped.

The initial source quality assessment identified zero orphan records.

## Business Analytics

SQL analysis supports business questions such as:

- Monthly revenue and month-over-month trends.
- Top-performing products by category.
- Customer lifetime value and segmentation.
- Payment method success rates.
- New versus returning customer analysis.

## Power BI Integration

Power BI Desktop has been connected to the local PostgreSQL warehouse using Import mode.

The following analytical tables were selected:

- `dim_customer`
- `dim_product`
- `dim_date`
- `fact_order_items`
- `fact_payments`

The interactive dashboard development remains a future enhancement.

## Project Limitations and Future Improvements

- Extend incremental processing to support comprehensive change data capture, including hard deletes and changes outside the lookback window.
- Develop and publish the Power BI dashboard.
- Expand automated monitoring and alerting.
- Enhance analytical reporting and business performance metrics.
- Introduce production deployment and scheduling.

## Repository Documentation

Detailed project documentation is available in:

`docs/submission/`

- `project_overview.md` — Project background, objectives, and scope.
- `architecture.md` — Data platform architecture and processing flow.
- `implementation.md` — Technical implementation details.
- `testing_results.md` — Testing evidence and validation results.

## Project Status

The core data ingestion, transformation, dimensional modelling, incremental processing, pipeline orchestration, and testing components have been implemented.

Power BI dashboard development and further production enhancements remain outstanding.

---

**Project:** Online Retail Data Engineering & Analytics Platform  
**Database:** PostgreSQL (`retail_dw`)  
**Source:** Supabase (`shop`)