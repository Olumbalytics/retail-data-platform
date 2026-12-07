{{ config(
    materialized = 'table',

    pre_hook = [
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_payments_pkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_payments_source_payment_id_key CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_payments_customer_key_fkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_payments_payment_date_key_fkey CASCADE"
    ],

    post_hook = [
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_payments_pkey PRIMARY KEY (payment_fact_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_payments_source_payment_id_key UNIQUE (source_payment_id)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_payments_customer_key_fkey FOREIGN KEY (customer_key) REFERENCES analytics.dim_customer (customer_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_payments_payment_date_key_fkey FOREIGN KEY (payment_date_key) REFERENCES analytics.dim_date (date_key)"
    ]
) }}

WITH payment_data AS (

    SELECT
        p.payment_id,
        p.order_id,
        dc.customer_key,
        p.payment_method,
        p.payment_status,
        p.amount,
        p.transaction_ref,
        p.paid_at,
        p.created_at,
        p.updated_at

    FROM {{ ref('stg_payments') }} p

    INNER JOIN {{ ref('stg_orders') }} o
        ON p.order_id = o.order_id

    INNER JOIN {{ ref('dim_customer') }} dc
        ON o.customer_id = dc.customer_id

)

SELECT
    payment_id::BIGINT AS payment_fact_key,
    payment_id::BIGINT AS source_payment_id,
    order_id,
    customer_key,

    TO_CHAR(
        (COALESCE(paid_at, created_at) AT TIME ZONE 'UTC')::DATE,
        'YYYYMMDD'
    )::INTEGER AS payment_date_key,

    paid_at,

    COALESCE(paid_at, created_at)
        AS payment_event_timestamp,

    CASE
        WHEN paid_at IS NOT NULL THEN 'paid_at'
        ELSE 'created_at_fallback'
    END AS payment_date_basis,

    payment_method,
    payment_status,
    amount,
    transaction_ref,
    created_at,
    updated_at

FROM payment_data