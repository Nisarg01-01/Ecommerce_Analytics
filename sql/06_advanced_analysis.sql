-- Advanced SQL analyses for E-Commerce Operations Analytics.
-- Run after sql/05_create_views.sql.

-- 1) Fulfillment delay analysis by month, seller state, customer state, and category.
WITH fulfillment AS (
    SELECT
        purchase_month,
        seller_state,
        customer_state,
        category_name,
        COUNT(DISTINCT order_id) AS orders,
        SUM(price) AS gross_revenue,
        AVG(days_to_delivery) AS avg_days_to_delivery,
        AVG(delivery_vs_estimate_days) AS avg_delivery_vs_estimate_days,
        100.0 * AVG(is_late) AS late_delivery_pct,
        AVG(review_score) AS avg_review_score
    FROM public.vw_order_item_facts
    WHERE order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
    GROUP BY purchase_month, seller_state, customer_state, category_name
),
ranked AS (
    SELECT
        *,
        RANK() OVER (
            PARTITION BY purchase_month
            ORDER BY late_delivery_pct DESC NULLS LAST, orders DESC
        ) AS monthly_lateness_rank
    FROM fulfillment
    WHERE orders >= 10
)
SELECT *
FROM ranked
ORDER BY purchase_month, monthly_lateness_rank, gross_revenue DESC;

-- 2) Monthly cohort retention using customer_unique_id.
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        order_id,
        DATE_TRUNC('month', order_purchase_timestamp)::date AS order_month
    FROM public.vw_order_item_facts
    WHERE customer_unique_id IS NOT NULL
      AND order_purchase_timestamp IS NOT NULL
    GROUP BY customer_unique_id, order_id, DATE_TRUNC('month', order_purchase_timestamp)::date
),
cohorts AS (
    SELECT
        customer_unique_id,
        MIN(order_month) AS cohort_month
    FROM customer_orders
    GROUP BY customer_unique_id
),
retention AS (
    SELECT
        c.cohort_month,
        co.order_month,
        (
            DATE_PART('year', co.order_month) * 12 + DATE_PART('month', co.order_month)
        ) - (
            DATE_PART('year', c.cohort_month) * 12 + DATE_PART('month', c.cohort_month)
        ) AS cohort_age_months,
        COUNT(DISTINCT co.customer_unique_id) AS active_customers
    FROM customer_orders co
    JOIN cohorts c
        ON c.customer_unique_id = co.customer_unique_id
    GROUP BY c.cohort_month, co.order_month
)
SELECT
    cohort_month,
    cohort_age_months,
    active_customers,
    FIRST_VALUE(active_customers) OVER (
        PARTITION BY cohort_month
        ORDER BY cohort_age_months
    ) AS cohort_size,
    ROUND(
        100.0 * active_customers / NULLIF(
            FIRST_VALUE(active_customers) OVER (
                PARTITION BY cohort_month
                ORDER BY cohort_age_months
            ),
            0
        ),
        2
    ) AS retention_pct
FROM retention
ORDER BY cohort_month, cohort_age_months;

-- 3) Revenue funnel by order status, including revenue tied to each status.
WITH order_values AS (
    SELECT
        o.order_id,
        o.order_status,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS purchase_month,
        SUM(oi.price) AS gross_revenue,
        SUM(oi.freight_value) AS freight_revenue
    FROM public.olist_orders o
    LEFT JOIN public.olist_order_items oi
        ON oi.order_id = o.order_id
    GROUP BY o.order_id, o.order_status, DATE_TRUNC('month', o.order_purchase_timestamp)::date
),
status_summary AS (
    SELECT
        order_status,
        COUNT(*) AS orders,
        SUM(gross_revenue) AS gross_revenue,
        SUM(freight_revenue) AS freight_revenue
    FROM order_values
    GROUP BY order_status
)
SELECT
    order_status,
    orders,
    ROUND(100.0 * orders / SUM(orders) OVER (), 2) AS order_share_pct,
    ROUND(gross_revenue, 2) AS gross_revenue,
    ROUND(100.0 * gross_revenue / NULLIF(SUM(gross_revenue) OVER (), 0), 2) AS revenue_share_pct,
    RANK() OVER (ORDER BY orders DESC) AS status_rank
FROM status_summary
ORDER BY orders DESC;

-- 4) Seller performance scorecard with revenue rank, delivery rank, and review rank.
WITH seller_metrics AS (
    SELECT
        seller_id,
        seller_state,
        seller_city,
        COUNT(*) AS items_sold,
        COUNT(DISTINCT order_id) AS orders,
        SUM(price) AS gross_revenue,
        AVG(price) AS avg_item_price,
        AVG(days_to_delivery) AS avg_days_to_delivery,
        AVG(delivery_vs_estimate_days) AS avg_delivery_vs_estimate_days,
        100.0 * AVG(is_late) AS late_delivery_pct,
        AVG(review_score) AS avg_review_score
    FROM public.vw_order_item_facts
    WHERE seller_id IS NOT NULL
    GROUP BY seller_id, seller_state, seller_city
),
seller_ranked AS (
    SELECT
        *,
        RANK() OVER (ORDER BY gross_revenue DESC) AS revenue_rank,
        RANK() OVER (ORDER BY late_delivery_pct ASC NULLS LAST, orders DESC) AS on_time_rank,
        RANK() OVER (ORDER BY avg_review_score DESC NULLS LAST, orders DESC) AS review_rank,
        NTILE(4) OVER (ORDER BY gross_revenue DESC) AS revenue_quartile
    FROM seller_metrics
    WHERE orders >= 20
)
SELECT *
FROM seller_ranked
ORDER BY revenue_rank;

-- 5) Payment behavior by order-value segment and payment type.
WITH order_values AS (
    SELECT
        order_id,
        SUM(price) AS order_revenue
    FROM public.vw_order_item_facts
    WHERE product_id IS NOT NULL
    GROUP BY order_id
),
payment_values AS (
    SELECT
        order_id,
        payment_type,
        SUM(payment_value) AS payment_value,
        AVG(payment_installments) AS avg_installments
    FROM public.olist_order_payments
    GROUP BY order_id, payment_type
),
segmented AS (
    SELECT
        ov.order_id,
        CASE
            WHEN ov.order_revenue < 50 THEN '01. Under R$50'
            WHEN ov.order_revenue < 100 THEN '02. R$50-R$99'
            WHEN ov.order_revenue < 250 THEN '03. R$100-R$249'
            WHEN ov.order_revenue < 500 THEN '04. R$250-R$499'
            ELSE '05. R$500+'
        END AS order_value_segment,
        pv.payment_type,
        ov.order_revenue,
        pv.payment_value,
        pv.avg_installments
    FROM order_values ov
    JOIN payment_values pv
        ON pv.order_id = ov.order_id
)
SELECT
    order_value_segment,
    payment_type,
    COUNT(DISTINCT order_id) AS orders,
    ROUND(SUM(order_revenue), 2) AS gross_revenue,
    ROUND(SUM(payment_value), 2) AS payment_value,
    ROUND(AVG(avg_installments), 2) AS avg_installments,
    ROUND(100.0 * COUNT(DISTINCT order_id) / SUM(COUNT(DISTINCT order_id)) OVER (PARTITION BY order_value_segment), 2) AS segment_order_share_pct
FROM segmented
GROUP BY order_value_segment, payment_type
ORDER BY order_value_segment, orders DESC;

-- 6) Geographic demand: top categories within each customer state.
WITH state_category AS (
    SELECT
        customer_state,
        category_name,
        COUNT(DISTINCT order_id) AS orders,
        COUNT(*) AS items,
        SUM(price) AS gross_revenue,
        AVG(price) AS avg_item_price
    FROM public.vw_order_item_facts
    WHERE customer_state IS NOT NULL
      AND category_name IS NOT NULL
    GROUP BY customer_state, category_name
),
ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY customer_state ORDER BY gross_revenue DESC) AS category_rank_in_state,
        100.0 * gross_revenue / NULLIF(SUM(gross_revenue) OVER (PARTITION BY customer_state), 0) AS state_revenue_share_pct
    FROM state_category
)
SELECT *
FROM ranked
WHERE category_rank_in_state <= 5
ORDER BY customer_state, category_rank_in_state;

-- 7) Review score relationship with delivery speed and lateness.
SELECT
    COUNT(DISTINCT order_id) AS reviewed_orders,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    ROUND(AVG(days_to_delivery), 2) AS avg_days_to_delivery,
    ROUND(AVG(delivery_vs_estimate_days), 2) AS avg_delivery_vs_estimate_days,
    ROUND(100.0 * AVG(is_late), 2) AS late_delivery_pct,
    ROUND(CORR(review_score::numeric, days_to_delivery::numeric)::numeric, 4) AS review_delivery_corr,
    ROUND(CORR(review_score::numeric, delivery_vs_estimate_days::numeric)::numeric, 4) AS review_lateness_corr
FROM public.vw_order_item_facts
WHERE review_score IS NOT NULL
  AND days_to_delivery IS NOT NULL
  AND delivery_vs_estimate_days IS NOT NULL;
