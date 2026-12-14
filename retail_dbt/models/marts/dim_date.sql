{{ config(
    materialized = 'table',

    pre_hook = [
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS dim_date_pkey CASCADE",
        "ALTER TABLE IF EXISTS {{ this }} DROP CONSTRAINT IF EXISTS dim_date_full_date_key CASCADE"
    ],

    post_hook = [
        "ALTER TABLE {{ this }} ADD CONSTRAINT dim_date_pkey PRIMARY KEY (date_key)",
        "ALTER TABLE {{ this }} ADD CONSTRAINT dim_date_full_date_key UNIQUE (full_date)"
    ]
) }}

WITH source_dates AS (

    SELECT signup_date::DATE AS event_date
    FROM {{ ref('stg_customers') }}

    UNION ALL

    SELECT (order_date AT TIME ZONE 'UTC')::DATE
    FROM {{ ref('stg_orders') }}

    UNION ALL

    SELECT
        (COALESCE(paid_at, created_at) AT TIME ZONE 'UTC')::DATE
    FROM {{ ref('stg_payments') }}

),

date_bounds AS (

    SELECT
        DATE_TRUNC(
            'year',
            MIN(event_date)
        )::DATE AS start_date,

        (
            DATE_TRUNC(
                'year',
                MAX(event_date)
            )
            + INTERVAL '1 year'
            - INTERVAL '1 day'
        )::DATE AS end_date


    FROM source_dates

),

calendar AS (

    SELECT
        GENERATE_SERIES(
            start_date::TIMESTAMP,
            end_date::TIMESTAMP,
            INTERVAL '1 day'
        )::DATE AS full_date

    FROM date_bounds

)

SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::INTEGER AS date_key,
    full_date,
    EXTRACT(YEAR FROM full_date)::INTEGER AS calendar_year,
    EXTRACT(QUARTER FROM full_date)::INTEGER AS calendar_quarter,
    EXTRACT(MONTH FROM full_date)::INTEGER AS calendar_month,
    BTRIM(TO_CHAR(full_date, 'FMMonth')) AS month_name,
    EXTRACT(DAY FROM full_date)::INTEGER AS day_of_month,
    EXTRACT(ISODOW FROM full_date)::INTEGER AS day_of_week,
    BTRIM(TO_CHAR(full_date, 'FMDay')) AS day_name,
    EXTRACT(ISODOW FROM full_date) IN (6, 7) AS is_weekend

FROM calendar