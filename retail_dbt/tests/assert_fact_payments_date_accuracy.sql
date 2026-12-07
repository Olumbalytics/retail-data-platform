
SELECT
    payment_fact_key

FROM {{ ref('fact_payments') }}

WHERE

    (
        payment_date_basis = 'paid_at'
        AND (
            paid_at IS NULL
            OR payment_event_timestamp IS DISTINCT FROM paid_at
        )
    )

    OR

    (
        payment_date_basis = 'created_at_fallback'
        AND (
            paid_at IS NOT NULL
            OR payment_event_timestamp IS DISTINCT FROM created_at
        )
    )

    OR

    payment_date_key IS DISTINCT FROM
        TO_CHAR(
            (payment_event_timestamp AT TIME ZONE 'UTC')::DATE,
            'YYYYMMDD'
        )::INTEGER
