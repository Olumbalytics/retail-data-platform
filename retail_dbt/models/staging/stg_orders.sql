WITH source AS (

    SELECT *
    FROM {{ source('retail_source', 'orders') }}

),

cleaned AS (

    SELECT
        order_id,
        customer_id,
        shipping_address_id,
        order_date,
        LOWER(TRIM(status)) AS status,
        total_amount,
        created_at,
        updated_at,
        ingested_at

    FROM source

)

SELECT *
FROM cleaned