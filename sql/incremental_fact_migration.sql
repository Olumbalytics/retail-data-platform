
-- =====================================================
-- INCREMENTAL FACT TABLE MIGRATION
-- Adds and backfills source ingestion watermarks.
-- =====================================================

BEGIN;

-- Add watermark columns.
ALTER TABLE analytics.fact_order_items
ADD COLUMN IF NOT EXISTS source_loaded_at TIMESTAMPTZ;

ALTER TABLE analytics.fact_payments
ADD COLUMN IF NOT EXISTS source_loaded_at TIMESTAMPTZ;


-- Ensure source-derived keys can be explicitly merged.
ALTER TABLE analytics.fact_order_items
ALTER COLUMN order_item_fact_key DROP IDENTITY IF EXISTS;

ALTER TABLE analytics.fact_payments
ALTER COLUMN payment_fact_key DROP IDENTITY IF EXISTS;


-- Backfill existing order-item records.
UPDATE analytics.fact_order_items f

SET source_loaded_at = GREATEST(
    oi.ingested_at,
    o.ingested_at,
    p.ingested_at
)

FROM staging.order_items oi

INNER JOIN staging.orders o
    ON oi.order_id = o.order_id

INNER JOIN staging.products p
    ON oi.product_id = p.product_id

WHERE f.source_order_item_id = oi.order_item_id
  AND f.source_loaded_at IS NULL;


-- Backfill existing payment records.
UPDATE analytics.fact_payments f

SET source_loaded_at = GREATEST(
    p.ingested_at,
    o.ingested_at
)

FROM staging.payments p

INNER JOIN staging.orders o
    ON p.order_id = o.order_id

WHERE f.source_payment_id = p.payment_id
  AND f.source_loaded_at IS NULL;

COMMIT;
