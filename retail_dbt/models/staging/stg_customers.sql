
WITH source AS (

    SELECT *
    FROM {{ source('retail_source', 'customers') }}

),

cleaned AS (

    SELECT
        customer_id,

        INITCAP(TRIM(first_name)) AS first_name,

        INITCAP(TRIM(last_name)) AS last_name,

        LOWER(TRIM(email)) AS email,

        NULLIF(TRIM(phone), '') AS phone,

        signup_date,

        is_active,

        created_at,

        updated_at

    FROM source

)

SELECT *
FROM cleaned
