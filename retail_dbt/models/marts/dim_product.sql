{{ config(
    materialized = 'table',

    pre_hook = [
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS dim_product_pkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS dim_product_product_id_key CASCADE"
    ],

    post_hook = [
        "ALTER TABLE {{ this }} ADD CONSTRAINT dim_product_pkey PRIMARY KEY (product_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT dim_product_product_id_key UNIQUE (product_id)"
    ]
) }}

SELECT
    p.product_id::BIGINT AS product_key,
    p.product_id,
    p.category_id,
    c.category_name,
    p.sku,
    p.product_name,
    p.unit_price,
    p.cost_price,
    p.is_active,
    p.created_at,
    p.updated_at

FROM {{ ref('stg_products') }} p

INNER JOIN {{ ref('stg_categories') }} c
    ON p.category_id = c.category_id