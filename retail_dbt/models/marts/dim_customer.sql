{{ config(
    materialized = 'table',

    pre_hook = [
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS dim_customer_pkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS dim_customer_customer_id_key CASCADE"
    ],

    post_hook = [
        "ALTER TABLE {{ this }} ADD CONSTRAINT dim_customer_pkey PRIMARY KEY (customer_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT dim_customer_customer_id_key UNIQUE (customer_id)"
    ]
) }}

SELECT
    customer_id::BIGINT AS customer_key,
    customer_id,
    first_name,
    last_name,
    email,
    phone,
    signup_date,
    is_active,
    created_at,
    updated_at

FROM {{ ref('stg_customers') }}