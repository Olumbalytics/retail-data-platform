# End-to-End Retail Data Engineering and Analytics Platform

## 1. Project Overview

This project focuses on the design and implementation of an end-to-end retail data engineering and analytics platform.

The platform extracts retail transactional data from a Supabase PostgreSQL source, ingests it into a local PostgreSQL data warehouse, transforms the data using dbt, and organizes it into an analytical star schema for business intelligence and reporting.

The solution also incorporates data quality testing, incremental data processing, pipeline orchestration, execution monitoring, and SQL-based business analysis.

## 2. Problem Statement

Retail businesses generate data across customers, products, orders, order items, addresses, and payment transactions.

Without a structured data management and transformation process, these datasets can be difficult to consolidate, validate, maintain, and use for business decision-making.

This project addresses that challenge by developing a centralized data warehouse and automated data processing workflow that converts raw retail data into structured, reliable, and analysis-ready datasets.

## 3. Project Objectives

The objectives are to:

1. Extract data from a PostgreSQL-based retail source.
2. Build Python-based data ingestion processes.
3. Store raw data in a centralized PostgreSQL warehouse.
4. Profile source data and assess data quality.
5. Transform raw datasets using dbt.
6. Develop a dimensional star schema.
7. Implement incremental data processing.
8. Automate pipeline execution and monitoring.
9. Apply data quality tests and reconciliation checks.
10. Perform SQL-based business analysis.

## 4. Technologies Used

| Technology | Purpose |
|---|---|
| Python | Data extraction, ingestion, and pipeline orchestration |
| PostgreSQL | Source connectivity and data warehousing |
| Supabase | Source database platform |
| SQL | Data validation, transformation, and business analysis |
| dbt | Data transformation, modelling, and automated testing |
| Git and GitHub | Version control and project collaboration |
| Power BI | Analytical data connectivity and future dashboard development |

## 5. Data Scope

The source database contains seven tables:

- Customers
- Addresses
- Categories
- Products
- Orders
- Order items
- Payments

The initial source profile recorded 7,565 records across these tables.

## 6. Data Warehouse Architecture

The warehouse uses four principal schemas:

- staging: stores ingested source data.
- transform: contains dbt staging models.
- analytics: contains dimensional models and business facts.
- ops: stores pipeline execution and monitoring records.

The analytical layer contains three dimension tables:

- dim_customer
- dim_product
- dim_date

It also contains two fact tables:

- fact_order_items
- fact_payments

## 7. Project Outcome

The project delivers a functioning retail data engineering workflow that integrates source data, performs transformations, validates data quality, builds analytical models, and supports repeatable pipeline execution.

SQL analytical queries provide insights into revenue performance, product performance, customer purchasing behaviour, and payment transactions.

Power BI connectivity has been established. The development of interactive dashboards is reserved for a subsequent phase.

## 8. Project Status

The core data engineering and analytical warehouse implementation has been completed and tested.

The Power BI dashboard development remains a future enhancement.
