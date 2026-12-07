
-- ADVANCED SQL BUSINESS ANALYSIS

-- ANALYSIS 1: MONTHLY REVENUE AND MONTH-OVER-MONTH GROWTH


WITH order_lines AS (

    SELECT
        order_id,
        customer_key,

        DATE_TRUNC(
            'month',
            order_timestamp AT TIME ZONE 'UTC'
        )::DATE AS month_start,

        LOWER(TRIM(order_status)) AS order_status,

        quantity,
        gross_line_amount,
        discount_amount,
        net_line_amount

    FROM analytics.fact_order_items

),

month_bounds AS (

    SELECT
        DATE_TRUNC('month', MIN(month_start))::DATE
            AS first_month,

        DATE_TRUNC('month', MAX(month_start))::DATE
            AS last_month

    FROM order_lines

),

calendar_months AS (

    SELECT
        GENERATE_SERIES(
            first_month,
            last_month,
            INTERVAL '1 month'
        )::DATE AS month_start

    FROM month_bounds

),

monthly_metrics AS (

    SELECT

        month_start,

        COUNT(DISTINCT order_id) FILTER (
            WHERE order_status IN ('completed', 'complete')
        ) AS completed_orders,

        COUNT(DISTINCT customer_key) FILTER (
            WHERE order_status IN ('completed', 'complete')
        ) AS purchasing_customers,

        COUNT(*) FILTER (
            WHERE order_status IN ('completed', 'complete')
              AND quantity < 0
        ) AS negative_quantity_lines,

        ROUND(
            COALESCE(
                SUM(gross_line_amount) FILTER (
                    WHERE order_status IN ('completed', 'complete')
                ),
                0
            ),
            2
        ) AS gross_revenue,

        ROUND(
            COALESCE(
                SUM(discount_amount) FILTER (
                    WHERE order_status IN ('completed', 'complete')
                ),
                0
            ),
            2
        ) AS total_discounts,

        ROUND(
            COALESCE(
                SUM(net_line_amount) FILTER (
                    WHERE order_status IN ('completed', 'complete')
                ),
                0
            ),
            2
        ) AS net_revenue,

        COUNT(DISTINCT order_id) FILTER (
            WHERE order_status = 'shipped'
        ) AS shipped_orders,

        ROUND(
            COALESCE(
                SUM(net_line_amount) FILTER (
                    WHERE order_status = 'shipped'
                ),
                0
            ),
            2
        ) AS shipped_net_amount

    FROM order_lines

    GROUP BY month_start

),

complete_monthly_data AS (

    SELECT
        c.month_start,

        COALESCE(m.completed_orders, 0) AS completed_orders,

        COALESCE(m.purchasing_customers, 0)
            AS purchasing_customers,

        COALESCE(m.negative_quantity_lines, 0)
            AS negative_quantity_lines,

        COALESCE(m.gross_revenue, 0) AS gross_revenue,

        COALESCE(m.total_discounts, 0) AS total_discounts,

        COALESCE(m.net_revenue, 0) AS net_revenue,

        COALESCE(m.shipped_orders, 0) AS shipped_orders,

        COALESCE(m.shipped_net_amount, 0)
            AS shipped_net_amount

    FROM calendar_months c

    LEFT JOIN monthly_metrics m
        ON c.month_start = m.month_start

),

revenue_comparison AS (

    SELECT
        *,

        LAG(net_revenue) OVER (
            ORDER BY month_start
        ) AS previous_month_net_revenue

    FROM complete_monthly_data

)

SELECT

    TO_CHAR(month_start, 'YYYY-MM') AS reporting_month,

    completed_orders,

    purchasing_customers,

    negative_quantity_lines,

    gross_revenue,

    total_discounts,

    net_revenue,

    shipped_orders,

    shipped_net_amount,

    previous_month_net_revenue,

    ROUND(
        net_revenue - previous_month_net_revenue,
        2
    ) AS month_over_month_change,

    CASE

        WHEN previous_month_net_revenue IS NULL
            THEN NULL

        WHEN previous_month_net_revenue = 0
            THEN NULL

        ELSE ROUND(
            (
                (net_revenue - previous_month_net_revenue)
                / previous_month_net_revenue
            ) * 100,
            2
        )

    END AS month_over_month_growth_pct

FROM revenue_comparison

ORDER BY month_start;



-- ANALYSIS 2: TOP FIVE PRODUCTS BY REVENUE PER CATEGORY

WITH eligible_sales AS (

    SELECT
        f.order_id,
        f.product_key,
        f.quantity,
        f.gross_line_amount,
        f.discount_amount,
        f.net_line_amount,

        p.product_id,
        p.product_name,
        p.category_id,
        p.category_name

    FROM analytics.fact_order_items f

    INNER JOIN analytics.dim_product p
        ON f.product_key = p.product_key

    WHERE LOWER(TRIM(f.order_status))
        IN ('completed', 'complete')

),

product_performance AS (

    SELECT

        category_id,
        category_name,

        product_id,
        product_name,

        COUNT(DISTINCT order_id) AS completed_orders,

        COUNT(*) AS total_order_lines,

        SUM(quantity) AS net_units_sold,

        ROUND(SUM(gross_line_amount), 2)
            AS gross_revenue,

        ROUND(SUM(discount_amount), 2)
            AS total_discounts,

        ROUND(SUM(net_line_amount), 2)
            AS net_revenue

    FROM eligible_sales

    GROUP BY
        category_id,
        category_name,
        product_id,
        product_name

),

ranked_products AS (

    SELECT

        *,

        RANK() OVER (
            PARTITION BY category_id
            ORDER BY net_revenue DESC
        ) AS revenue_rank,

        SUM(net_revenue) OVER (
            PARTITION BY category_id
        ) AS category_net_revenue

    FROM product_performance

)

SELECT

    category_id,
    category_name,

    revenue_rank,

    product_id,
    product_name,

    completed_orders,
    total_order_lines,
    net_units_sold,

    gross_revenue,
    total_discounts,
    net_revenue,

    ROUND(
        net_revenue / NULLIF(category_net_revenue, 0) * 100,
        2
    ) AS category_revenue_contribution_pct

FROM ranked_products

WHERE revenue_rank <= 5

ORDER BY
    category_name,
    revenue_rank,
    product_id;
