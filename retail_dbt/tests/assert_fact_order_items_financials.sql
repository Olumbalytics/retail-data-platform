
SELECT
    source_order_item_id

FROM {{ ref('fact_order_items') }}

WHERE

    quantity IS NULL
    OR quantity = 0

    OR discount_pct IS NULL
    OR discount_pct < 0
    OR discount_pct > 100

    OR gross_line_amount IS DISTINCT FROM
        ROUND(quantity::NUMERIC * unit_price, 2)

    OR discount_amount IS DISTINCT FROM
        ROUND(gross_line_amount * discount_pct / 100.0, 2)

    OR net_line_amount IS DISTINCT FROM
        ROUND(
            gross_line_amount * (1 - discount_pct / 100.0),
            2
        )

    OR estimated_line_cost_amount IS DISTINCT FROM
        CASE
            WHEN unit_cost_price IS NOT NULL
            THEN ROUND(quantity * unit_cost_price, 2)
        END

    OR estimated_gross_profit_amount IS DISTINCT FROM
        CASE
            WHEN unit_cost_price IS NOT NULL
            THEN ROUND(
                net_line_amount - quantity * unit_cost_price,
                2
            )
        END
