-- Optional Tableau extract exports.
-- Create dashboard/exports before running this file.
-- Run from the project root after sql/05_create_views.sql.

\copy (SELECT * FROM public.vw_executive_monthly) TO 'dashboard/exports/vw_executive_monthly.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_state_revenue) TO 'dashboard/exports/vw_state_revenue.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_category_revenue) TO 'dashboard/exports/vw_category_revenue.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_fulfillment_ops) TO 'dashboard/exports/vw_fulfillment_ops.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_seller_scorecard) TO 'dashboard/exports/vw_seller_scorecard.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_payment_segments) TO 'dashboard/exports/vw_payment_segments.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_customer_cohorts) TO 'dashboard/exports/vw_customer_cohorts.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_state_category_demand) TO 'dashboard/exports/vw_state_category_demand.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_review_delivery_relationship) TO 'dashboard/exports/vw_review_delivery_relationship.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy (SELECT * FROM public.vw_review_distribution) TO 'dashboard/exports/vw_review_distribution.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
