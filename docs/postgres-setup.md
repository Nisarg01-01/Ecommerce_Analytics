# PostgreSQL Setup

Use these files to load the Olist Kaggle dataset into PostgreSQL:

1. Run `sql/01_create_tables.sql` to create the tables.
2. Run `sql/02_load_data.sql` inside `psql` to bulk load the CSV files from `data/`.
3. Run `sql/03_post_load.sql` to add relationships, indexes, and validation queries.

Recommended load order:

1. `olist_customers`
2. `olist_geolocation`
3. `olist_orders`
4. `olist_order_items`
5. `olist_order_payments`
6. `olist_order_reviews`
7. `olist_products`
8. `olist_sellers`
9. `product_category_name_translation`

If you want, the next step can be adding constraints, indexes, and a small validation query set after import.

Validation checks in `sql/03_post_load.sql`:

1. Row counts for every table.
2. Orders without customers.
3. Order items without matching orders, products, or sellers.