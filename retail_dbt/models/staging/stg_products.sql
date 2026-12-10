WITH source AS (

    SELECT *
    FROM {{ source('retail_source', 'products') }}

),

cleaned AS (

    SELECT
        product_id,
        category_id,
        UPPER(TRIM(sku)) AS sku,
        NULLIF(TRIM(product_name), '') AS product_name,
        unit_price,
        cost_price,
        is_active,
        created_at,
        updated_at,
        ingested_at

    FROM source

)

SELECT *
FROM cleaned