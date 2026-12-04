
-- ============================================================
-- RETAIL DATA PLATFORM
-- STAGE 5: DATA WAREHOUSE TABLE CREATION
-- Database: retail_dw
-- Source: Supabase PostgreSQL, schema shop
-- ============================================================


-- STEP 1: CREATE SCHEMAS
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;


-- ============================================================
-- STEP 2: CREATE STAGING TABLES
-- These mirror the seven Supabase source tables.
-- ============================================================


-- 2.1 CUSTOMERS
CREATE TABLE IF NOT EXISTS staging.customers (
    customer_id BIGINT PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    signup_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2.2 ADDRESSES
CREATE TABLE IF NOT EXISTS staging.addresses (
    address_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    address_type TEXT NOT NULL,
    address_line TEXT NOT NULL,
    city TEXT NOT NULL,
    state TEXT NOT NULL,
    country TEXT NOT NULL,
    postal_code TEXT,
    is_default BOOLEAN NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2.3 CATEGORIES
CREATE TABLE IF NOT EXISTS staging.categories (
    category_id INTEGER PRIMARY KEY,
    category_name TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2.4 PRODUCTS
CREATE TABLE IF NOT EXISTS staging.products (
    product_id BIGINT PRIMARY KEY,
    category_id INTEGER NOT NULL,
    sku TEXT NOT NULL,
    product_name TEXT NOT NULL,
    unit_price NUMERIC NOT NULL,
    cost_price NUMERIC,
    is_active BOOLEAN NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2.5 ORDERS
CREATE TABLE IF NOT EXISTS staging.orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    shipping_address_id BIGINT,
    order_date TIMESTAMPTZ NOT NULL,
    status TEXT NOT NULL,
    total_amount NUMERIC NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2.6 ORDER ITEMS
CREATE TABLE IF NOT EXISTS staging.order_items (
    order_item_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC NOT NULL,
    discount_pct NUMERIC NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2.7 PAYMENTS
CREATE TABLE IF NOT EXISTS staging.payments (
    payment_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    payment_method TEXT NOT NULL,
    payment_status TEXT NOT NULL,
    amount NUMERIC NOT NULL,
    transaction_ref TEXT,
    paid_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- STEP 3: CREATE ANALYTICS DIMENSION TABLES
-- ============================================================


-- 3.1 CUSTOMER DIMENSION
CREATE TABLE IF NOT EXISTS analytics.dim_customer (
    customer_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT NOT NULL UNIQUE,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    signup_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);


-- 3.2 PRODUCT DIMENSION
-- Category details are included to make product analysis easier.
CREATE TABLE IF NOT EXISTS analytics.dim_product (
    product_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id BIGINT NOT NULL UNIQUE,
    category_id INTEGER NOT NULL,
    category_name TEXT NOT NULL,
    sku TEXT NOT NULL,
    product_name TEXT NOT NULL,
    unit_price NUMERIC NOT NULL,
    cost_price NUMERIC,
    is_active BOOLEAN NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);


-- 3.3 DATE DIMENSION
CREATE TABLE IF NOT EXISTS analytics.dim_date (
    date_key INTEGER PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    calendar_year INTEGER NOT NULL,
    calendar_quarter INTEGER NOT NULL,
    calendar_month INTEGER NOT NULL,
    month_name TEXT NOT NULL,
    day_of_month INTEGER NOT NULL,
    day_of_week INTEGER NOT NULL,
    day_name TEXT NOT NULL,
    is_weekend BOOLEAN NOT NULL
);


-- ============================================================
-- STEP 4: CREATE ANALYTICS FACT TABLES
-- ============================================================


-- 4.1 ORDER ITEMS FACT
-- Grain: one row per source order item.
CREATE TABLE IF NOT EXISTS analytics.fact_order_items (
    order_item_fact_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    source_order_item_id BIGINT NOT NULL UNIQUE,

    order_id BIGINT NOT NULL,

    customer_key BIGINT NOT NULL
        REFERENCES analytics.dim_customer(customer_key),

    product_key BIGINT NOT NULL
        REFERENCES analytics.dim_product(product_key),

    order_date_key INTEGER NOT NULL
        REFERENCES analytics.dim_date(date_key),

    order_timestamp TIMESTAMPTZ NOT NULL,

    order_status TEXT NOT NULL,

    order_total_amount NUMERIC NOT NULL,

    shipping_address_id BIGINT,

    quantity INTEGER NOT NULL,

    unit_price NUMERIC NOT NULL,

    discount_pct NUMERIC NOT NULL,

    gross_line_amount NUMERIC NOT NULL
);


-- 4.2 PAYMENTS FACT
-- Grain: one row per payment transaction.
CREATE TABLE IF NOT EXISTS analytics.fact_payments (
    payment_fact_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    source_payment_id BIGINT NOT NULL UNIQUE,

    order_id BIGINT NOT NULL,

    payment_date_key INTEGER
        REFERENCES analytics.dim_date(date_key),

    paid_at TIMESTAMPTZ,

    payment_method TEXT NOT NULL,

    payment_status TEXT NOT NULL,

    amount NUMERIC NOT NULL,

    transaction_ref TEXT,

    created_at TIMESTAMPTZ NOT NULL,

    updated_at TIMESTAMPTZ NOT NULL
);


-- ============================================================
-- STEP 5: CREATE USEFUL INDEXES
-- ============================================================


CREATE INDEX IF NOT EXISTS idx_staging_orders_customer
ON staging.orders(customer_id);

CREATE INDEX IF NOT EXISTS idx_staging_orders_order_date
ON staging.orders(order_date);

CREATE INDEX IF NOT EXISTS idx_staging_order_items_order
ON staging.order_items(order_id);

CREATE INDEX IF NOT EXISTS idx_staging_order_items_product
ON staging.order_items(product_id);

CREATE INDEX IF NOT EXISTS idx_staging_payments_order
ON staging.payments(order_id);

CREATE INDEX IF NOT EXISTS idx_analytics_fact_order
ON analytics.fact_order_items(order_id);

CREATE INDEX IF NOT EXISTS idx_analytics_fact_customer
ON analytics.fact_order_items(customer_key);

CREATE INDEX IF NOT EXISTS idx_analytics_fact_product
ON analytics.fact_order_items(product_key);

CREATE INDEX IF NOT EXISTS idx_analytics_fact_date
ON analytics.fact_order_items(order_date_key);

CREATE INDEX IF NOT EXISTS idx_analytics_fact_payment_order
ON analytics.fact_payments(order_id);


-- ============================================================
-- STEP 6: VERIFY TABLE CREATION
-- ============================================================

SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema IN ('staging', 'analytics')
AND table_type = 'BASE TABLE'
ORDER BY table_schema, table_name;


-- ============================================================
-- END OF WAREHOUSE DDL
-- ============================================================
