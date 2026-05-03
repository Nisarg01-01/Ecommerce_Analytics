-- Tableau data layer for the Olist E-Commerce Operations dashboard.
-- Run after sql/01_create_tables.sql, sql/02_load_data.sql, and sql/03_post_load.sql.

CREATE OR REPLACE VIEW public.vw_order_item_facts AS
SELECT
    o.order_id,
    oi.order_item_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_state,
    c.customer_city,
    oi.product_id,
    COALESCE(pt.product_category_name_english, p.product_category_name, 'unknown') AS category_name,
    oi.seller_id,
    s.seller_state,
    s.seller_city,
    o.order_status,
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp)::date AS purchase_month,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    oi.price,
    oi.freight_value,
    (oi.price + oi.freight_value) AS item_total_value,
    EXTRACT(EPOCH FROM (o.order_approved_at - o.order_purchase_timestamp)) / 3600.0 AS hours_to_approval,
    EXTRACT(EPOCH FROM (o.order_delivered_carrier_date - o.order_approved_at)) / 86400.0 AS days_approval_to_carrier,
    EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0 AS days_to_delivery,
    EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_estimated_delivery_date)) / 86400.0 AS delivery_vs_estimate_days,
    CASE
        WHEN o.order_delivered_customer_date IS NULL OR o.order_estimated_delivery_date IS NULL THEN NULL
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1
        ELSE 0
    END AS is_late,
    r.review_score
FROM public.olist_orders o
JOIN public.olist_customers c
    ON c.customer_id = o.customer_id
LEFT JOIN public.olist_order_items oi
    ON oi.order_id = o.order_id
LEFT JOIN public.olist_products p
    ON p.product_id = oi.product_id
LEFT JOIN public.product_category_name_translation pt
    ON pt.product_category_name = p.product_category_name
LEFT JOIN public.olist_sellers s
    ON s.seller_id = oi.seller_id
LEFT JOIN public.olist_order_reviews r
    ON r.order_id = o.order_id;

CREATE OR REPLACE VIEW public.vw_executive_monthly AS
WITH order_values AS (
    SELECT
        order_id,
        purchase_month,
        COUNT(*) AS items,
        SUM(price) AS gross_revenue,
        SUM(freight_value) AS freight_revenue,
        AVG(days_to_delivery) AS avg_days_to_delivery,
        AVG(delivery_vs_estimate_days) AS avg_delivery_vs_estimate_days,
        MAX(is_late) AS is_late,
        AVG(review_score) AS avg_review_score
    FROM public.vw_order_item_facts
    WHERE purchase_month IS NOT NULL
    GROUP BY order_id, purchase_month
)
SELECT
    purchase_month,
    COUNT(*) AS orders,
    SUM(items) AS items,
    SUM(gross_revenue) AS gross_revenue,
    SUM(freight_revenue) AS freight_revenue,
    SUM(gross_revenue) / NULLIF(COUNT(*), 0) AS average_order_value,
    AVG(avg_days_to_delivery) AS avg_days_to_delivery,
    AVG(avg_delivery_vs_estimate_days) AS avg_delivery_vs_estimate_days,
    100.0 * AVG(is_late) AS late_delivery_pct,
    AVG(avg_review_score) AS avg_review_score,
    SUM(SUM(gross_revenue)) OVER (ORDER BY purchase_month) AS cumulative_revenue,
    LAG(SUM(gross_revenue)) OVER (ORDER BY purchase_month) AS prior_month_revenue,
    100.0 * (
        SUM(gross_revenue) - LAG(SUM(gross_revenue)) OVER (ORDER BY purchase_month)
    ) / NULLIF(LAG(SUM(gross_revenue)) OVER (ORDER BY purchase_month), 0) AS revenue_mom_pct
FROM order_values
GROUP BY purchase_month;

CREATE OR REPLACE VIEW public.vw_category_revenue AS
SELECT
    category_name,
    COUNT(*) AS items_sold,
    COUNT(DISTINCT order_id) AS orders,
    SUM(price) AS gross_revenue,
    AVG(price) AS avg_item_price,
    AVG(review_score) AS avg_review_score,
    AVG(days_to_delivery) AS avg_days_to_delivery,
    100.0 * AVG(is_late) AS late_delivery_pct
FROM public.vw_order_item_facts
WHERE product_id IS NOT NULL
GROUP BY category_name;

CREATE OR REPLACE VIEW public.vw_state_revenue AS
SELECT
    customer_state,
    COUNT(DISTINCT order_id) AS orders,
    COUNT(*) AS items,
    SUM(price) AS gross_revenue,
    AVG(price) AS avg_item_price,
    AVG(review_score) AS avg_review_score,
    AVG(days_to_delivery) AS avg_days_to_delivery,
    100.0 * AVG(is_late) AS late_delivery_pct
FROM public.vw_order_item_facts
WHERE customer_state IS NOT NULL
GROUP BY customer_state;

CREATE OR REPLACE VIEW public.vw_fulfillment_ops AS
SELECT
    purchase_month,
    customer_state,
    seller_state,
    category_name,
    COUNT(DISTINCT order_id) AS orders,
    COUNT(*) AS items,
    SUM(price) AS gross_revenue,
    AVG(days_to_delivery) AS avg_days_to_delivery,
    AVG(delivery_vs_estimate_days) AS avg_delivery_vs_estimate_days,
    100.0 * AVG(is_late) AS late_delivery_pct,
    AVG(review_score) AS avg_review_score
FROM public.vw_order_item_facts
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
GROUP BY purchase_month, customer_state, seller_state, category_name;

CREATE OR REPLACE VIEW public.vw_seller_scorecard AS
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
)
SELECT
    seller_metrics.*,
    RANK() OVER (ORDER BY gross_revenue DESC) AS revenue_rank,
    RANK() OVER (ORDER BY late_delivery_pct DESC NULLS LAST, orders DESC) AS late_delivery_rank,
    RANK() OVER (PARTITION BY seller_state ORDER BY gross_revenue DESC) AS state_revenue_rank
FROM seller_metrics;

CREATE OR REPLACE VIEW public.vw_payment_segments AS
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
)
SELECT
    CASE
        WHEN ov.order_revenue < 50 THEN '01. Under R$50'
        WHEN ov.order_revenue < 100 THEN '02. R$50-R$99'
        WHEN ov.order_revenue < 250 THEN '03. R$100-R$249'
        WHEN ov.order_revenue < 500 THEN '04. R$250-R$499'
        ELSE '05. R$500+'
    END AS order_value_segment,
    pv.payment_type,
    COUNT(DISTINCT ov.order_id) AS orders,
    SUM(ov.order_revenue) AS gross_revenue,
    SUM(pv.payment_value) AS payment_value,
    AVG(pv.avg_installments) AS avg_installments
FROM order_values ov
JOIN payment_values pv
    ON pv.order_id = ov.order_id
GROUP BY order_value_segment, pv.payment_type;

CREATE OR REPLACE VIEW public.vw_customer_cohorts AS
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
    order_month,
    cohort_age_months,
    active_customers,
    FIRST_VALUE(active_customers) OVER (
        PARTITION BY cohort_month
        ORDER BY cohort_age_months
    ) AS cohort_size,
    100.0 * active_customers / NULLIF(
        FIRST_VALUE(active_customers) OVER (
            PARTITION BY cohort_month
            ORDER BY cohort_age_months
        ),
        0
    ) AS retention_pct
FROM retention;

CREATE OR REPLACE VIEW public.vw_state_category_demand AS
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
)
SELECT
    *,
    RANK() OVER (PARTITION BY customer_state ORDER BY gross_revenue DESC) AS category_rank_in_state,
    100.0 * gross_revenue / NULLIF(SUM(gross_revenue) OVER (PARTITION BY customer_state), 0) AS state_revenue_share_pct
FROM state_category;

CREATE OR REPLACE VIEW public.vw_review_delivery_relationship AS
SELECT
    customer_state,
    category_name,
    COUNT(DISTINCT order_id) AS reviewed_orders,
    AVG(review_score) AS avg_review_score,
    AVG(days_to_delivery) AS avg_days_to_delivery,
    AVG(delivery_vs_estimate_days) AS avg_delivery_vs_estimate_days,
    100.0 * AVG(is_late) AS late_delivery_pct,
    CORR(review_score::numeric, days_to_delivery::numeric) AS review_delivery_corr,
    CORR(review_score::numeric, delivery_vs_estimate_days::numeric) AS review_lateness_corr
FROM public.vw_order_item_facts
WHERE review_score IS NOT NULL
  AND days_to_delivery IS NOT NULL
  AND delivery_vs_estimate_days IS NOT NULL
GROUP BY customer_state, category_name;

CREATE OR REPLACE VIEW public.vw_review_distribution AS
SELECT
    review_score,
    COUNT(*) AS reviews,
    100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS share_pct
FROM public.olist_order_reviews
GROUP BY review_score;
