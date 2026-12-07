
SELECT
    s.payment_id AS unmatched_payment_id

FROM {{ ref('stg_payments') }} s

LEFT JOIN {{ ref('fact_payments') }} f
    ON s.payment_id = f.source_payment_id

WHERE f.source_payment_id IS NULL

UNION ALL

SELECT
    f.source_payment_id

FROM {{ ref('fact_payments') }} f

LEFT JOIN {{ ref('stg_payments') }} s
    ON f.source_payment_id = s.payment_id

WHERE s.payment_id IS NULL
