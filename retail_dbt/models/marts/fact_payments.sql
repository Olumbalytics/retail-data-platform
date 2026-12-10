
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'source_payment_id'
    )
}}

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
        p.updated_at,

        GREATEST(
            p.ingested_at,
            o.ingested_at
        ) AS source_loaded_at

    FROM {{ ref('stg_payments') }} p

    INNER JOIN {{ ref('stg_orders') }} o
        ON p.order_id = o.order_id

    INNER JOIN {{ ref('dim_customer') }} dc
        ON o.customer_id = dc.customer_id

),

changed_payments AS (

    SELECT *
    FROM payment_data

    {% if is_incremental() %}

    WHERE source_loaded_at >= COALESCE (

    (

        SELECT MAX(source_loaded_at)
        FROM {{ this }}
    ) - INTERVAL '5 minutes',

            '1900-01-01'::TIMESTAMPTZ

    )

    {% endif %}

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
    updated_at,

    source_loaded_at

FROM changed_payments
