
SELECT
    s.order_item_id AS unmatched_order_item_id

FROM {{ ref('stg_order_items') }} s

LEFT JOIN {{ ref('fact_order_items') }} f
    ON s.order_item_id = f.source_order_item_id

WHERE f.source_order_item_id IS NULL

UNION ALL

SELECT
    f.source_order_item_id

FROM {{ ref('fact_order_items') }} f

LEFT JOIN {{ ref('stg_order_items') }} s
    ON f.source_order_item_id = s.order_item_id

WHERE s.order_item_id IS NULL
