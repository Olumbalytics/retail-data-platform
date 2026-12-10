
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'source_order_item_id'
    )
}}

WITH order_lines AS (

    SELECT
        oi.order_item_id,
        oi.order_id,

        dc.customer_key,
        dp.product_key,

        o.order_date,
        o.status AS order_status,
        o.total_amount AS order_total_amount,
        o.shipping_address_id,

        oi.quantity,
        oi.unit_price,
        oi.discount_pct,

        dp.cost_price AS unit_cost_price,

        GREATEST(
            oi.ingested_at,
            o.ingested_at,
            p.ingested_at
        ) AS source_loaded_at

    FROM {{ ref('stg_order_items') }} oi

    INNER JOIN {{ ref('stg_orders') }} o
        ON oi.order_id = o.order_id

    INNER JOIN {{ ref('stg_products') }} p
        ON oi.product_id = p.product_id

    INNER JOIN {{ ref('dim_customer') }} dc
        ON o.customer_id = dc.customer_id

    INNER JOIN {{ ref('dim_product') }} dp
        ON oi.product_id = dp.product_id

),

changed_order_lines AS (

    SELECT *
    FROM order_lines

    {% if is_incremental() %}

    WHERE source_loaded_at >= COALESCE (

    (

        SELECT MAX(source_loaded_at)
        FROM {{ this }}
    ) - INTERVAL '5 minutes',

            '1900-01-01'::TIMESTAMPTZ

    )

    {% endif %}

),

calculated AS (

    SELECT
        *,

        ROUND(
            quantity::NUMERIC * unit_price,
            2
        ) AS gross_line_amount

    FROM changed_order_lines

)

SELECT

    order_item_id::BIGINT AS order_item_fact_key,

    order_item_id::BIGINT AS source_order_item_id,

    order_id,

    customer_key,
    product_key,

    TO_CHAR(
        (order_date AT TIME ZONE 'UTC')::DATE,
        'YYYYMMDD'
    )::INTEGER AS order_date_key,

    order_date AS order_timestamp,

    order_status,
    order_total_amount,
    shipping_address_id,

    quantity,

    CASE
        WHEN quantity < 0 THEN TRUE
        ELSE FALSE
    END AS is_negative_quantity,

    unit_price,
    discount_pct,

    gross_line_amount,

    ROUND(
        gross_line_amount * discount_pct / 100.0,
        2
    ) AS discount_amount,

    ROUND(
        gross_line_amount * (1 - discount_pct / 100.0),
        2
    ) AS net_line_amount,

    unit_cost_price,

    CASE
        WHEN unit_cost_price IS NOT NULL
        THEN ROUND(quantity * unit_cost_price, 2)
    END AS estimated_line_cost_amount,

    CASE
        WHEN unit_cost_price IS NOT NULL
        THEN ROUND(
            gross_line_amount * (1 - discount_pct / 100.0)
            - quantity * unit_cost_price,
            2
        )
    END AS estimated_gross_profit_amount,

    source_loaded_at

FROM calculated
