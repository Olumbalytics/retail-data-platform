SELECT
    source_order_item_id,
    quantity,
    is_negative_quantity

FROM {{ ref('fact_order_items') }}

WHERE is_negative_quantity
    IS DISTINCT FROM (quantity < 0)