{{ config(
    materialized = 'table',

    pre_hook = [
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_order_items_pkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_order_items_source_order_item_id_key CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_order_items_customer_key_fkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_order_items_product_key_fkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS fact_order_items_order_date_key_fkey CASCADE"
    ],

    post_hook = [
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_order_items_pkey PRIMARY KEY (order_item_fact_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_order_items_source_order_item_id_key UNIQUE (source_order_item_id)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_order_items_customer_key_fkey FOREIGN KEY (customer_key) REFERENCES analytics.dim_customer (customer_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_order_items_product_key_fkey FOREIGN KEY (product_key) REFERENCES analytics.dim_product (product_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT fact_order_items_order_date_key_fkey FOREIGN KEY (order_date_key) REFERENCES analytics.dim_date (date_key)"
    ]
) }}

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
        dp.cost_price AS unit_cost_price

    FROM {{ ref('stg_order_items') }} oi

    INNER JOIN {{ ref('stg_orders') }} o
        ON oi.order_id = o.order_id

    INNER JOIN {{ ref('dim_customer') }} dc
        ON o.customer_id = dc.customer_id

    INNER JOIN {{ ref('dim_product') }} dp
        ON oi.product_id = dp.product_id

),

calculated AS (

    SELECT
        *,
        ROUND(quantity::NUMERIC * unit_price, 2)
            AS gross_line_amount

    FROM order_lines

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
    END AS estimated_gross_profit_amount

FROM calculated