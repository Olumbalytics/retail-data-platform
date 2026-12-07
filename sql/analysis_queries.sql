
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











-- ANALYSIS 3: CUSTOMER LIFETIME VALUE AND SEGMENTATION


WITH completed_order_lines AS (

    SELECT
        customer_key,
        order_id,
        order_timestamp,
        gross_line_amount,
        discount_amount,
        net_line_amount

    FROM analytics.fact_order_items

    WHERE LOWER(TRIM(order_status))
        IN ('completed', 'complete')

),

order_level AS (

    SELECT

        customer_key,
        order_id,

        MIN(order_timestamp) AS order_timestamp,

        ROUND(SUM(gross_line_amount), 2)
            AS order_gross_revenue,

        ROUND(SUM(discount_amount), 2)
            AS order_discount,

        ROUND(SUM(net_line_amount), 2)
            AS order_net_revenue

    FROM completed_order_lines

    GROUP BY
        customer_key,
        order_id

),

customer_lifetime AS (

    SELECT

        c.customer_key,
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.signup_date,
        c.is_active,

        COUNT(o.order_id) AS completed_order_count,

        MIN(o.order_timestamp)
            AS first_purchase_timestamp,

        MAX(o.order_timestamp)
            AS last_purchase_timestamp,

        ROUND(
            COALESCE(SUM(o.order_gross_revenue), 0),
            2
        ) AS lifetime_gross_revenue,

        ROUND(
            COALESCE(SUM(o.order_discount), 0),
            2
        ) AS lifetime_discounts,

        ROUND(
            COALESCE(SUM(o.order_net_revenue), 0),
            2
        ) AS lifetime_net_revenue,

        ROUND(
            AVG(o.order_net_revenue),
            2
        ) AS average_completed_order_value

    FROM analytics.dim_customer c

    LEFT JOIN order_level o
        ON c.customer_key = o.customer_key

    GROUP BY
        c.customer_key,
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.signup_date,
        c.is_active

),

positive_customer_percentiles AS (

    SELECT

        customer_key,

        PERCENT_RANK() OVER (
            ORDER BY lifetime_net_revenue ASC
        ) AS clv_percentile

    FROM customer_lifetime

    WHERE lifetime_net_revenue > 0

),

customer_segmentation AS (

    SELECT

        c.*,

        p.clv_percentile,

        CASE

            WHEN c.completed_order_count = 0
                THEN 'No completed purchases'

            WHEN c.lifetime_net_revenue <= 0
                THEN 'Zero or negative net value'

            WHEN p.clv_percentile >= 0.75
                THEN 'Platinum'

            WHEN p.clv_percentile >= 0.50
                THEN 'Gold'

            WHEN p.clv_percentile >= 0.25
                THEN 'Silver'

            ELSE 'Bronze'

        END AS customer_tier,

        RANK() OVER (
            ORDER BY c.lifetime_net_revenue DESC
        ) AS lifetime_value_rank

    FROM customer_lifetime c

    LEFT JOIN positive_customer_percentiles p
        ON c.customer_key = p.customer_key

)

SELECT

    customer_key,
    customer_id,

    first_name,
    last_name,
    email,

    signup_date,
    is_active,

    completed_order_count,

    first_purchase_timestamp,
    last_purchase_timestamp,

    lifetime_gross_revenue,
    lifetime_discounts,
    lifetime_net_revenue,

    average_completed_order_value,

    lifetime_value_rank,

    ROUND(
        (clv_percentile * 100)::NUMERIC,
        2
    ) AS clv_percentile_pct,

    customer_tier

FROM customer_segmentation

ORDER BY
    lifetime_net_revenue DESC,
    customer_id;










-- ANALYSIS 4: PAYMENT SUCCESS RATE BY PAYMENT METHOD



WITH payment_metrics AS (

    SELECT

        LOWER(TRIM(payment_method)) AS payment_method,

        COUNT(*) AS total_transactions,

        COUNT(*) FILTER (
            WHERE LOWER(TRIM(payment_status)) = 'successful'
        ) AS successful_transactions,

        COUNT(*) FILTER (
            WHERE LOWER(TRIM(payment_status)) = 'failed'
        ) AS failed_transactions,

        COUNT(*) FILTER (
            WHERE LOWER(TRIM(payment_status)) = 'pending'
        ) AS pending_transactions,

        COUNT(*) FILTER (
            WHERE LOWER(TRIM(payment_status)) = 'refunded'
        ) AS refunded_transactions,

        ROUND(
            SUM(amount) FILTER (
                WHERE LOWER(TRIM(payment_status)) = 'successful'
            ),
            2
        ) AS successful_payment_amount,

        ROUND(
            SUM(amount) FILTER (
                WHERE LOWER(TRIM(payment_status)) = 'refunded'
            ),
            2
        ) AS refunded_payment_amount

    FROM analytics.fact_payments

    GROUP BY LOWER(TRIM(payment_method))

),

calculated_rates AS (

    SELECT

        *,

        ROUND(
            (
                successful_transactions::NUMERIC
                / NULLIF(total_transactions, 0)
            ) * 100,
            2
        ) AS success_rate_pct,

        ROUND(
            (
                failed_transactions::NUMERIC
                / NULLIF(total_transactions, 0)
            ) * 100,
            2
        ) AS failure_rate_pct

    FROM payment_metrics

),

ranked_methods AS (

    SELECT

        *,

        RANK() OVER (
            ORDER BY success_rate_pct DESC
        ) AS success_rate_rank

    FROM calculated_rates

)

SELECT

    payment_method,

    success_rate_rank,

    total_transactions,

    successful_transactions,

    failed_transactions,

    pending_transactions,

    refunded_transactions,

    success_rate_pct,

    failure_rate_pct,

    successful_payment_amount,

    refunded_payment_amount

FROM ranked_methods

ORDER BY
    success_rate_rank,
    payment_method;









-- ANALYSIS 5: NEW VS RETURNING CUSTOMERS BY MONTH



WITH completed_orders AS (

    SELECT

        customer_key,
        order_id,

        DATE_TRUNC(
            'month',
            order_timestamp AT TIME ZONE 'UTC'
        )::DATE AS month_start,

        ROUND(
            SUM(net_line_amount),
            2
        ) AS order_net_revenue

    FROM analytics.fact_order_items

    WHERE LOWER(TRIM(order_status))
        IN ('completed', 'complete')

    GROUP BY
        customer_key,
        order_id,
        DATE_TRUNC(
            'month',
            order_timestamp AT TIME ZONE 'UTC'
        )::DATE

),

customer_first_purchase AS (

    SELECT

        customer_key,

        MIN(month_start) AS first_purchase_month

    FROM completed_orders

    GROUP BY customer_key

),

customer_monthly_activity AS (

    SELECT

        o.month_start,
        o.customer_key,
        f.first_purchase_month,

        COUNT(DISTINCT o.order_id) AS completed_orders,

        ROUND(
            SUM(o.order_net_revenue),
            2
        ) AS customer_monthly_revenue,

        CASE

            WHEN o.month_start = f.first_purchase_month
                THEN 'New'

            ELSE 'Returning'

        END AS customer_type

    FROM completed_orders o

    INNER JOIN customer_first_purchase f
        ON o.customer_key = f.customer_key

    GROUP BY

        o.month_start,
        o.customer_key,
        f.first_purchase_month

),

monthly_metrics AS (

    SELECT

        month_start,

        COUNT(DISTINCT customer_key)
            AS total_active_customers,

        COUNT(DISTINCT customer_key) FILTER (
            WHERE customer_type = 'New'
        ) AS new_customers,

        COUNT(DISTINCT customer_key) FILTER (
            WHERE customer_type = 'Returning'
        ) AS returning_customers,

        SUM(completed_orders) FILTER (
            WHERE customer_type = 'New'
        ) AS new_customer_orders,

        SUM(completed_orders) FILTER (
            WHERE customer_type = 'Returning'
        ) AS returning_customer_orders,

        ROUND(
            COALESCE(
                SUM(customer_monthly_revenue) FILTER (
                    WHERE customer_type = 'New'
                ),
                0
            ),
            2
        ) AS new_customer_revenue,

        ROUND(
            COALESCE(
                SUM(customer_monthly_revenue) FILTER (
                    WHERE customer_type = 'Returning'
                ),
                0
            ),
            2
        ) AS returning_customer_revenue,

        ROUND(
            SUM(customer_monthly_revenue),
            2
        ) AS total_monthly_revenue

    FROM customer_monthly_activity

    GROUP BY month_start

),

month_bounds AS (

    SELECT

        MIN(month_start) AS first_month,
        MAX(month_start) AS last_month

    FROM monthly_metrics

),

calendar AS (

    SELECT

        GENERATE_SERIES(
            first_month,
            last_month,
            INTERVAL '1 month'
        )::DATE AS month_start

    FROM month_bounds

),

complete_monthly_data AS (

    SELECT

        c.month_start,

        COALESCE(m.total_active_customers, 0)
            AS total_active_customers,

        COALESCE(m.new_customers, 0)
            AS new_customers,

        COALESCE(m.returning_customers, 0)
            AS returning_customers,

        COALESCE(m.new_customer_orders, 0)
            AS new_customer_orders,

        COALESCE(m.returning_customer_orders, 0)
            AS returning_customer_orders,

        COALESCE(m.new_customer_revenue, 0)
            AS new_customer_revenue,

        COALESCE(m.returning_customer_revenue, 0)
            AS returning_customer_revenue,

        COALESCE(m.total_monthly_revenue, 0)
            AS total_monthly_revenue

    FROM calendar c

    LEFT JOIN monthly_metrics m
        ON c.month_start = m.month_start

)

SELECT

    TO_CHAR(month_start, 'YYYY-MM')
        AS reporting_month,

    total_active_customers,

    new_customers,

    returning_customers,

    new_customer_orders,

    returning_customer_orders,

    new_customer_revenue,

    returning_customer_revenue,

    total_monthly_revenue,

    ROUND(
        new_customers::NUMERIC
        / NULLIF(total_active_customers, 0) * 100,
        2
    ) AS new_customer_rate_pct,

    ROUND(
        returning_customers::NUMERIC
        / NULLIF(total_active_customers, 0) * 100,
        2
    ) AS returning_customer_rate_pct

FROM complete_monthly_data

ORDER BY month_start;
