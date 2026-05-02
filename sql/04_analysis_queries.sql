-- Core business metrics for the Olist dataset.
-- Run this after the load and post-load scripts.

-- 1) Monthly revenue and order volume
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
    COUNT(DISTINCT o.order_id) AS orders,
    COUNT(oi.order_id) AS items,
    ROUND(SUM(oi.price), 2) AS gross_revenue,
    ROUND(SUM(oi.freight_value), 2) AS freight_revenue
FROM public.olist_orders o
JOIN public.olist_order_items oi
    ON oi.order_id = o.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 2) Revenue by product category
SELECT
    COALESCE(pt.product_category_name_english, p.product_category_name, 'unknown') AS category_name,
    COUNT(*) AS items_sold,
    COUNT(DISTINCT oi.order_id) AS orders,
    ROUND(SUM(oi.price), 2) AS gross_revenue,
    ROUND(AVG(oi.price), 2) AS avg_item_price
FROM public.olist_order_items oi
JOIN public.olist_products p
    ON p.product_id = oi.product_id
LEFT JOIN public.product_category_name_translation pt
    ON pt.product_category_name = p.product_category_name
GROUP BY 1
ORDER BY gross_revenue DESC, items_sold DESC
LIMIT 20;

-- 3) Top states by revenue and order volume
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS orders,
    COUNT(*) AS items,
    ROUND(SUM(oi.price), 2) AS gross_revenue,
    ROUND(AVG(oi.price), 2) AS avg_item_price
FROM public.olist_orders o
JOIN public.olist_customers c
    ON c.customer_id = o.customer_id
JOIN public.olist_order_items oi
    ON oi.order_id = o.order_id
GROUP BY 1
ORDER BY gross_revenue DESC, orders DESC;

-- 4) Delivery performance by month
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
    COUNT(*) AS orders_with_delivery_dates,
    ROUND(AVG(EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0), 2) AS avg_days_to_delivery,
    ROUND(AVG(EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_estimated_delivery_date)) / 86400.0), 2) AS avg_delivery_vs_estimate_days,
    ROUND(100.0 * AVG(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END), 2) AS late_delivery_pct
FROM public.olist_orders o
WHERE o.order_purchase_timestamp IS NOT NULL
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 5) Review score distribution
SELECT
    review_score,
    COUNT(*) AS reviews,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM public.olist_order_reviews
GROUP BY 1
ORDER BY 1;

-- 6) Payment mix and average payment value
SELECT
    payment_type,
    COUNT(*) AS payment_rows,
    COUNT(DISTINCT order_id) AS orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS avg_payment_value,
    ROUND(AVG(payment_installments), 2) AS avg_installments
FROM public.olist_order_payments
GROUP BY 1
ORDER BY total_payment_value DESC;

-- 7) Seller performance by revenue
SELECT
    s.seller_state,
    s.seller_city,
    s.seller_id,
    COUNT(*) AS items_sold,
    COUNT(DISTINCT oi.order_id) AS orders,
    ROUND(SUM(oi.price), 2) AS gross_revenue,
    ROUND(AVG(oi.price), 2) AS avg_item_price
FROM public.olist_order_items oi
JOIN public.olist_sellers s
    ON s.seller_id = oi.seller_id
GROUP BY 1, 2, 3
ORDER BY gross_revenue DESC, items_sold DESC
LIMIT 20;

-- 8) Repeat customer check using the customer_unique_id
SELECT
    CASE
        WHEN order_count = 1 THEN '1 order'
        WHEN order_count = 2 THEN '2 orders'
        WHEN order_count BETWEEN 3 AND 5 THEN '3-5 orders'
        ELSE '6+ orders'
    END AS customer_bucket,
    COUNT(*) AS customers
FROM (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT customer_id) AS customer_rows,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM public.olist_customers c
    LEFT JOIN public.olist_orders o
        ON o.customer_id = c.customer_id
    GROUP BY 1
) customer_orders
GROUP BY 1
ORDER BY 1;

-- 9) Order status summary
SELECT
    order_status,
    COUNT(*) AS orders
FROM public.olist_orders
GROUP BY 1
ORDER BY orders DESC, order_status;
