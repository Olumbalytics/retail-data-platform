# Testing and Validation Results

## 1. Introduction

This document presents the testing and validation activities performed during the development of the End-to-End Retail Data Engineering and Analytics Platform.

Testing covered source data profiling, record reconciliation, transformation quality, dimensional model integrity, incremental processing, pipeline orchestration, and repeatability.

## 2. Source Data Validation

The source database contained seven retail tables.

The initial source profiling exercise recorded the following results:

| Source Table | Record Count |
|---|---:|
| customers | 310 |
| addresses | 465 |
| categories | 8 |
| products | 48 |
| orders | 1,500 |
| order_items | 3,651 |
| payments | 1,583 |
| **Total** | **7,565** |

The source profiling process confirmed that all seven expected tables were available.

## 3. Data Quality Assessment

Data quality checks were performed to assess the reliability of the source datasets.

The assessment covered:

- Missing primary keys.
- Duplicate primary keys.
- Referential integrity.
- Orphan records.
- Data completeness.
- Transactional data consistency.

The initial referential integrity assessment identified zero orphan records across the tested source relationships.

## 4. dbt Transformation Testing

Automated tests were implemented using dbt.

The tests covered:

- Primary-key uniqueness.
- Not-null constraints.
- Referential relationships.
- Fact table reconciliation.
- Financial calculation accuracy.
- Date dimension continuity.
- Payment date accuracy.
- Negative-quantity record handling.

The latest reported full test execution produced the following result:

| Test Result | Count |
|---|---:|
| Passed | 63 |
| Failed | 0 |
| Warnings | 0 |
| Skipped | 0 |

All 63 tests passed in the reported full test run.

## 5. Incremental Processing Validation

Incremental processing was implemented for the order-item and payment fact models.

Controlled update and restoration tests were performed to verify that the incremental processing logic could identify and update existing records.

The validation covered:

- Updating an existing order-item record.
- Verifying the corresponding analytical fact record.
- Restoring the original order-item value.
- Updating an existing payment record.
- Verifying the corresponding analytical payment record.
- Restoring the original payment value.

The controlled tests completed successfully without introducing duplicate fact records.

## 6. Pipeline Orchestration Testing

The Python pipeline controller was tested to verify the coordinated execution of ingestion, dbt transformations, dimension refreshes, constraint restoration, incremental fact processing, and automated testing.

Pipeline execution and individual step statuses were recorded in:

- ops.pipeline_runs
- ops.pipeline_step_runs

A controlled pipeline failure test was also performed to validate failure recording and monitoring behaviour.

## 7. Pipeline Repeatability Testing

A repeatability test was conducted by executing the pipeline again after a successful run.

The second execution completed successfully.

The following record counts remained unchanged:

| Warehouse Table | Records |
|---|---:|
| staging.customers | 310 |
| staging.addresses | 465 |
| staging.categories | 8 |
| staging.products | 48 |
| staging.orders | 1,500 |
| staging.order_items | 3,651 |
| staging.payments | 1,583 |
| analytics.dim_customer | 310 |
| analytics.dim_product | 48 |
| analytics.fact_order_items | 3,651 |
| analytics.fact_payments | 1,583 |

The date dimension contained 618 records at the time of the reported repeatability test.

The repeatability test demonstrated that subsequent pipeline execution did not introduce duplicate records or unexpectedly change the reported table counts.

## 8. Analytical Model Integrity

The analytical warehouse was designed with three dimension tables and two fact tables.

Foreign-key relationships were restored and verified after dimension table refreshes.

The model structure supports analytical relationships between customers, products, dates, order items, and payment transactions.

## 9. Overall Testing Outcome

The reported testing activities demonstrated that:

1. All seven expected source tables were available.
2. Initial source profiling covered 7,565 records.
3. Initial source referential integrity checks identified zero orphan records.
4. All 63 dbt tests passed in the latest reported full test run.
5. Controlled incremental update and restoration tests completed successfully.
6. Pipeline orchestration and monitoring were implemented and tested.
7. A second pipeline execution completed successfully with unchanged reported record counts.

## 10. Known Limitations

The incremental processing strategy uses a five-minute lookback window. It does not provide complete change-data capture, and hard deletes or updates outside the lookback window are not automatically guaranteed to be detected.

The estimated gross profit calculations depend on the availability and reliability of product cost information. Records without cost information cannot provide a reliable estimated gross profit.

Power BI connectivity has been established, but interactive dashboard development remains a future enhancement.

## 11. Conclusion

The testing and validation activities provide evidence that the implemented data engineering platform can ingest, transform, validate, and organize retail datasets into a structured analytical warehouse.

The project establishes a foundation for reliable retail reporting, business analysis, and subsequent business intelligence development.

## Latest Validation Update — 14 December 2026

The date dimension was extended to cover two complete calendar years.

### Date Dimension Rebuild
- Model: `analytics.dim_date`
- Records created: 730
- Build status: Successful
- Build errors: 0
- Warnings: 0

### Focused Date Dimension Tests
- Tests executed: 7
- Passed: 7
- Failed: 0

### Full dbt Test Suite
Command: `dbt test --project-dir retail_dbt`

| Result | Count |
|---|---:|
| Passed | 63 |
| Failed | 0 |
| Warnings | 0 |
| Skipped | 0 |
| Total | 63 |

The complete dbt test suite executed successfully after the date dimension enhancement.

**Final validation status: All 63 dbt tests passed.**