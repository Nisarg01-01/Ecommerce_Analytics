# E-Commerce Operations Analytics

I built this project to practice the kind of end-to-end analytics work used in Data Analyst, Business Analyst, and BI roles: loading raw data, modeling it in SQL, validating the joins, writing analysis queries, and building a dashboard from clean reporting tables.

The project uses the public [Olist Brazilian E-Commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), which contains marketplace orders, customers, sellers, products, payments, reviews, and delivery timestamps.

## What I Analyzed

The main business questions I focused on were:

- How are revenue and order volume trending month over month?
- Which product categories and customer states generate the most revenue?
- Where are late deliveries concentrated?
- Which sellers have high revenue but also create delivery risk?
- How do customers behave after their first purchase?
- How does payment mix change across order value segments?

## Tools Used

- PostgreSQL for database loading, joins, constraints, indexes, and analysis
- SQL for CTEs, window functions, ranking, cohort analysis, and correlation checks
- Python with pandas, matplotlib, and seaborn for EDA
- Tableau for the dashboard
- Git/GitHub for version control

## Project Structure

```text
sql/        SQL scripts for schema, loading, validation, analysis, and Tableau views
notebooks/  Python exploratory analysis
```

The raw Kaggle files are not included in the repository. They should be downloaded separately into a local `data/` folder.

## SQL Pipeline

Run the files in this order after creating a PostgreSQL database named `ecommerce_analytics` and placing the CSV files in `data/`:

```bash
psql -U postgres -d ecommerce_analytics -f sql/01_create_tables.sql
psql -U postgres -d ecommerce_analytics -f sql/02_load_data.sql
psql -U postgres -d ecommerce_analytics -f sql/03_post_load.sql
psql -U postgres -d ecommerce_analytics -f sql/04_analysis_queries.sql
psql -U postgres -d ecommerce_analytics -f sql/05_create_views.sql
psql -U postgres -d ecommerce_analytics -f sql/06_advanced_analysis.sql
```

Optional CSV exports for Tableau:

```bash
mkdir -p dashboard/exports
psql -U postgres -d ecommerce_analytics -f sql/07_export_tableau_csvs.sql
```

## Main SQL Files

- `sql/01_create_tables.sql`: creates the 9 source tables.
- `sql/02_load_data.sql`: loads the Kaggle CSV files into PostgreSQL.
- `sql/03_post_load.sql`: adds relationships, indexes, and validation checks.
- `sql/04_analysis_queries.sql`: baseline business analysis.
- `sql/05_create_views.sql`: dashboard-ready reporting views.
- `sql/06_advanced_analysis.sql`: deeper analyses for fulfillment, cohorts, sellers, payments, geography, and reviews.
- `sql/07_export_tableau_csvs.sql`: exports reporting views to CSV for Tableau Public.

## Dashboard Pages

I built the Tableau dashboard around four pages:

- Executive Overview: revenue, order volume, AOV, delivery time, review score, and monthly trends.
- Fulfillment Operations: late delivery trends, delayed states, and category-level fulfillment metrics.
- Seller Performance: seller revenue concentration, late delivery risk, and seller scorecard.
- Customer, Payment, and Retention: cohort retention, payment mix, and top categories by state.

Tableau Public cannot publish a live connection to a local PostgreSQL database, so the dashboard can be built from the generated CSV extracts when publishing publicly.

## Current Status

- PostgreSQL schema and load scripts are complete.
- Validation checks and indexes are included.
- Baseline and advanced SQL analysis scripts are complete.
- Tableau reporting views and CSV export script are included.
- Python EDA notebook is included.
- Tableau workbook is saved locally and will be linked here after publishing.
