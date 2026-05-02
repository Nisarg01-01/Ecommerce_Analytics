DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_olist_orders_customer'
    ) THEN
        ALTER TABLE public.olist_orders
            ADD CONSTRAINT fk_olist_orders_customer
            FOREIGN KEY (customer_id)
            REFERENCES public.olist_customers (customer_id);
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_olist_order_items_order'
    ) THEN
        ALTER TABLE public.olist_order_items
            ADD CONSTRAINT fk_olist_order_items_order
            FOREIGN KEY (order_id)
            REFERENCES public.olist_orders (order_id);
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_olist_order_items_product'
    ) THEN
        ALTER TABLE public.olist_order_items
            ADD CONSTRAINT fk_olist_order_items_product
            FOREIGN KEY (product_id)
            REFERENCES public.olist_products (product_id);
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_olist_order_items_seller'
    ) THEN
        ALTER TABLE public.olist_order_items
            ADD CONSTRAINT fk_olist_order_items_seller
            FOREIGN KEY (seller_id)
            REFERENCES public.olist_sellers (seller_id);
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_olist_order_payments_order'
    ) THEN
        ALTER TABLE public.olist_order_payments
            ADD CONSTRAINT fk_olist_order_payments_order
            FOREIGN KEY (order_id)
            REFERENCES public.olist_orders (order_id);
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_olist_order_reviews_order'
    ) THEN
        ALTER TABLE public.olist_order_reviews
            ADD CONSTRAINT fk_olist_order_reviews_order
            FOREIGN KEY (order_id)
            REFERENCES public.olist_orders (order_id);
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_olist_orders_customer_id
    ON public.olist_orders (customer_id);

CREATE INDEX IF NOT EXISTS idx_olist_orders_purchase_timestamp
    ON public.olist_orders (order_purchase_timestamp);

CREATE INDEX IF NOT EXISTS idx_olist_order_items_order_id
    ON public.olist_order_items (order_id);

CREATE INDEX IF NOT EXISTS idx_olist_order_items_product_id
    ON public.olist_order_items (product_id);

CREATE INDEX IF NOT EXISTS idx_olist_order_items_seller_id
    ON public.olist_order_items (seller_id);

CREATE INDEX IF NOT EXISTS idx_olist_order_payments_order_id
    ON public.olist_order_payments (order_id);

CREATE INDEX IF NOT EXISTS idx_olist_order_reviews_order_id
    ON public.olist_order_reviews (order_id);

CREATE INDEX IF NOT EXISTS idx_olist_products_category_name
    ON public.olist_products (product_category_name);

CREATE INDEX IF NOT EXISTS idx_olist_sellers_state
    ON public.olist_sellers (seller_state);

SELECT 'olist_customers' AS table_name, COUNT(*) AS row_count FROM public.olist_customers
UNION ALL
SELECT 'olist_geolocation' AS table_name, COUNT(*) AS row_count FROM public.olist_geolocation
UNION ALL
SELECT 'olist_orders' AS table_name, COUNT(*) AS row_count FROM public.olist_orders
UNION ALL
SELECT 'olist_order_items' AS table_name, COUNT(*) AS row_count FROM public.olist_order_items
UNION ALL
SELECT 'olist_order_payments' AS table_name, COUNT(*) AS row_count FROM public.olist_order_payments
UNION ALL
SELECT 'olist_order_reviews' AS table_name, COUNT(*) AS row_count FROM public.olist_order_reviews
UNION ALL
SELECT 'olist_products' AS table_name, COUNT(*) AS row_count FROM public.olist_products
UNION ALL
SELECT 'olist_sellers' AS table_name, COUNT(*) AS row_count FROM public.olist_sellers
UNION ALL
SELECT 'product_category_name_translation' AS table_name, COUNT(*) AS row_count FROM public.product_category_name_translation;

SELECT
    COUNT(*) AS orders_without_customers
FROM public.olist_orders o
LEFT JOIN public.olist_customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL;

SELECT
    COUNT(*) AS items_without_orders
FROM public.olist_order_items oi
LEFT JOIN public.olist_orders o ON o.order_id = oi.order_id
WHERE o.order_id IS NULL;

SELECT
    COUNT(*) AS items_without_products
FROM public.olist_order_items oi
LEFT JOIN public.olist_products p ON p.product_id = oi.product_id
WHERE p.product_id IS NULL;

SELECT
    COUNT(*) AS items_without_sellers
FROM public.olist_order_items oi
LEFT JOIN public.olist_sellers s ON s.seller_id = oi.seller_id
WHERE s.seller_id IS NULL;
