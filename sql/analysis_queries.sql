-- ============================================================================
-- Question 1: What is the monthly revenue, and how does it compare with the previous month?
-- ============================================================================
WITH monthly_revenue AS (
    SELECT
        d.year,
        d.month,
        d.month_name,
        ROUND(SUM(f.net_revenue), 2) AS total_revenue
    FROM analytics.fact_order_items f
    JOIN analytics.dim_date d ON f.order_date_sk = d.date_sk
    WHERE f.order_status <> 'cancelled'
    GROUP BY d.year, d.month, d.month_name
)
SELECT
    year,
    month,
    month_name,
    total_revenue,
    LAG(total_revenue) OVER (ORDER BY year, month) AS prev_month_revenue,
    ROUND(
        100.0 * (total_revenue - LAG(total_revenue) OVER (ORDER BY year, month))
        / NULLIF(LAG(total_revenue) OVER (ORDER BY year, month), 0),
        2
    ) AS mom_growth_pct
FROM monthly_revenue
ORDER BY year, month;
-- Interpretation:Monthly revenue rose steadily from 319,675.00 to a peak of 9,687,555.00 (with the largest Month-over-Month Growth Percentage jump of +1,022.51% in Month 2), before its falling -97.67% in the final incomplete month.



-- ============================================================================
-- Question 2: What are the top 5 products by revenue within each category?
-- ============================================================================
WITH product_category_revenue AS (
    SELECT
        p.category_name,
        p.product_name,
        ROUND(SUM(f.net_revenue), 2) AS product_revenue,
        RANK() OVER (
            PARTITION BY p.category_name
            ORDER BY SUM(f.net_revenue) DESC
        ) AS category_rank
    FROM analytics.fact_order_items f
    JOIN analytics.dim_products p ON f.product_sk = p.product_sk
    WHERE f.order_status <> 'cancelled'
    GROUP BY p.category_name, p.product_name
)
SELECT
    category_name,
    category_rank,
    product_name,
    product_revenue
FROM product_category_revenue
WHERE category_rank <= 5
ORDER BY category_name, category_rank;
-- Interpretation: Electronics leads all categories in top-product revenue, anchored by Smart Watch at 4,784,500.00, followed by Blender (3,488,800.00) in Home & Kitchen and Canvas Sneakers (2,628,150.00) in Fashion.



-- ============================================================================
-- Question 3: What is each customer's lifetime value, and which tier (Gold, Silver, Bronze) are they in?
-- ============================================================================
WITH customer_ltv AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.email,
        COUNT(DISTINCT f.order_id) AS total_orders,
        ROUND(SUM(f.net_revenue), 2) AS lifetime_value,
        NTILE(3) OVER (ORDER BY SUM(f.net_revenue) DESC) AS spend_bucket
    FROM analytics.fact_order_items f
    JOIN analytics.dim_customers c ON f.customer_sk = c.customer_sk
    WHERE f.order_status <> 'cancelled'
    GROUP BY c.customer_id, c.full_name, c.email
)
SELECT
    customer_id,
    full_name,
    email,
    total_orders,
    lifetime_value,
    CASE
        WHEN spend_bucket = 1 THEN 'Gold'
        WHEN spend_bucket = 2 THEN 'Silver'
        ELSE 'Bronze'
    END AS customer_tier
FROM customer_ltv
ORDER BY lifetime_value DESC;
-- Interpretation:Active buyers are segmented evenly across Gold, Silver, and Bronze tiers using NTILE(3), led by top Gold customer Halima Salami with a lifetime value of 691425.00 across 10 orders.



-- ============================================================================
-- Question 4: What is the payment success rate by payment method?
-- ============================================================================
SELECT
    payment_method,
    COUNT(*) AS total_attempts,
    COUNT(*) FILTER (WHERE payment_status = 'successful') AS successful_payments,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE payment_status = 'successful') / COUNT(*),
        2
    ) AS success_rate_pct
FROM analytics.fact_payments
GROUP BY payment_method
ORDER BY success_rate_pct DESC;
-- Interpretation:Across all five payment methods, payment on delivery achieved the highest reliability with a 79.55% success rate.



-- ============================================================================
-- Question 5: How many customers are new versus returning each month?
-- ============================================================================
WITH customer_orders AS (
    SELECT DISTINCT
        f.customer_sk,
        f.order_id,
        d.year,
        d.month,
        d.month_name,
        MIN(DATE_TRUNC('month', f.order_date)) OVER (PARTITION BY f.customer_sk) AS first_order_month,
        DATE_TRUNC('month', f.order_date) AS current_order_month
    FROM analytics.fact_order_items f
    JOIN analytics.dim_date d ON f.order_date_sk = d.date_sk
    WHERE f.order_status <> 'cancelled'
)
SELECT
    year,
    month,
    month_name,
    COUNT(DISTINCT CASE WHEN current_order_month = first_order_month THEN customer_sk END) AS new_customers,
    COUNT(DISTINCT CASE WHEN current_order_month > first_order_month THEN customer_sk END) AS returning_customers
FROM customer_orders
GROUP BY year, month, month_name
ORDER BY year, month;
-- Interpretation:Early months were led by new customer acquisition (peaking at 54 new buyers in February), until returning customers overtook new buyers in April (39 vs. 36) and peaked at 100 returning buyers in October, demonstrating strong repeat retention.
