-- BUSINESS ANALYSIS DATA PROFILING


-- 1. ORDER STATUS DISTRIBUTION

SELECT
    LOWER(TRIM(order_status)) AS order_status,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(*) AS total_order_lines,

    COUNT(*) FILTER (
        WHERE quantity < 0
    ) AS negative_quantity_lines,

    ROUND(SUM(net_line_amount), 2) AS net_line_amount

FROM analytics.fact_order_items

GROUP BY LOWER(TRIM(order_status))

ORDER BY total_orders DESC;


-- 2. PAYMENT STATUS AND METHOD DISTRIBUTION

SELECT
    LOWER(TRIM(payment_method)) AS payment_method,

    LOWER(TRIM(payment_status)) AS payment_status,

    COUNT(*) AS total_transactions,

    ROUND(SUM(amount), 2) AS total_transaction_amount,

    COUNT(*) FILTER (
        WHERE paid_at IS NULL
    ) AS missing_paid_at_records

FROM analytics.fact_payments

GROUP BY
    LOWER(TRIM(payment_method)),
    LOWER(TRIM(payment_status))

ORDER BY payment_method, payment_status;


-- 3. PAYMENT DATE BASIS DISTRIBUTION

SELECT
    payment_date_basis,

    COUNT(*) AS total_transactions,

    ROUND(SUM(amount), 2) AS total_amount

FROM analytics.fact_payments

GROUP BY payment_date_basis

ORDER BY payment_date_basis;


-- 4. CUSTOMER ORDER ACTIVITY

SELECT
    customer_key,

    COUNT(DISTINCT order_id) AS total_orders,

    MIN(order_timestamp) AS first_order,

    MAX(order_timestamp) AS last_order,

    ROUND(SUM(net_line_amount), 2) AS net_revenue

FROM analytics.fact_order_items

GROUP BY customer_key

ORDER BY net_revenue DESC

LIMIT 20;
