# E-Commerce Operations Analytics

This project analyzes the Olist Brazilian E-Commerce dataset, a public marketplace dataset with orders, customers, sellers, products, payments, reviews, and delivery timestamps. I used it to build an end-to-end analytics workflow starting from raw CSV files, loading the data into PostgreSQL, validating the relational model, writing SQL analysis, exploring the results in Python, and building a Tableau dashboard.

Dataset: [Olist Brazilian E-Commerce on Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## Project Goal

The goal was to understand marketplace performance from both a revenue and operations perspective. The analysis focuses on:

- Revenue and order trends over time
- Product category performance
- Regional demand by customer state
- Delivery speed and late delivery patterns
- Seller performance and operational risk
- Customer retention by cohort
- Payment behavior by order value segment
- Relationship between delivery lateness and review scores

## Dataset

The original dataset contains 9 CSV files:

- Customers
- Orders
- Order items
- Order payments
- Order reviews
- Products
- Sellers
- Geolocation
- Product category translation

The raw data is not included in this repository. It is expected to be downloaded from Kaggle and placed in a local `data/` folder.

## Implementation

I created the PostgreSQL pipeline in stages:

1. Created the source tables for all 9 Olist datasets.
2. Loaded the raw CSV files into PostgreSQL using `\copy`.
3. Added foreign keys, indexes, and validation checks.
4. Wrote baseline SQL queries for revenue, categories, states, delivery, reviews, payments, sellers, repeat customers, and order status.
5. Built advanced SQL analysis using CTEs, window functions, ranking, cohort logic, segmentation, and correlation.
6. Created dashboard-ready SQL views for Tableau.
7. Used Python for EDA and chart exports.

## Key Results

- Analyzed 98,666 orders across the marketplace.
- Gross revenue was R$13.65M.
- Average order value was R$138.37.
- Average delivery time was 12.44 days.
- Orders arrived 11.37 days before the estimated delivery date on average.
- Late delivery rate was 7.78%.
- Average review score was 4.08 / 5 across 95,830 reviewed orders.
- Delivery lateness had a negative correlation with review score at -0.2287.
- SP was the top revenue state with R$5.23M and 41,746 orders.
- `health_beauty` was the top revenue category with R$1.26M and 8,836 orders.

## Dashboard

I built the Tableau dashboard around four pages:

- Executive Overview: revenue, orders, average order value, delivery time, review score, and monthly trends.
- Fulfillment Operations: delayed states, late delivery trend, and category-level fulfillment metrics.
- Seller Performance: seller revenue concentration, late delivery risk, and seller scorecard.
- Customer, Payment, and Retention: cohort retention, payment mix by order value segment, and top categories by state.

## Repository Structure

```text
sql/        PostgreSQL schema, load scripts, validation, analysis, and dashboard views
notebooks/  Python exploratory data analysis
```

## Main Files

- `sql/01_create_tables.sql`: creates the source tables.
- `sql/02_load_data.sql`: loads the Kaggle CSV files.
- `sql/03_post_load.sql`: adds relationships, indexes, and validation checks.
- `sql/04_analysis_queries.sql`: baseline business analysis.
- `sql/05_create_views.sql`: reporting views for Tableau.
- `sql/06_advanced_analysis.sql`: advanced SQL analysis.
- `sql/07_export_tableau_csvs.sql`: CSV exports for dashboard data sources.
- `notebooks/01_eda.ipynb`: Python EDA and visualizations.

## Tools

- PostgreSQL
- SQL
- Python
- pandas
- matplotlib
- seaborn
- Tableau
- Git/GitHub
