# Olist E-commerce Analysis with SQL & Power BI

SQL analysis of ~100,000 real orders from **Olist**, a Brazilian online marketplace (2016–2018). The project answers business questions about revenue, products, delivery performance, customer retention and payments, using PostgreSQL, with the results shown in a 2-page Power BI dashboard.

## Dashboard

**Sales overview:** headline KPIs, monthly revenue and the top 10 categories.

![Sales overview dashboard](dashboard_sales.png)

**Delivery & reviews:** how delivery delays affect reviews, and late delivery rates by state.

![Delivery and reviews dashboard](dashboard_delivery.png)

## Key findings

1. **Late deliveries are the strongest driver of bad reviews.** Late orders average **2.27 stars** vs **4.29** for on-time orders, and **62%** of them get a 1–2 star review (vs 9% on time). Only 6.8% of orders arrive late.
2. **Every day of delay counts.** Orders just 1–3 days late already lose a full star (4.29 → 3.29). From one week late on, about **80%** of reviews are negative.
3. **Delivery problems grow with distance from São Paulo.** São Paulo has 4.5% late orders and an 8.7-day average delivery; Maranhão has 17.5% late and 21.5 days. **Rio de Janeiro** is the exception: close to São Paulo but 12.1% late across 12,310 orders, making it the biggest single opportunity to reduce bad reviews.
4. **Revenue grew 7.5× in 20 months** (Jan 2017 – Aug 2018), driven by more orders, not bigger ones: the average order value stayed between R$ 124 and R$ 149. Black Friday (Nov 2017) was the peak month, with revenue up 52% on October.
5. **Growth relied on new customers.** 97% of customers ordered only once, which makes retention the biggest untapped growth lever.
6. **No category dominates.** The top category (health & beauty) holds 9.3% of revenue, and the top 10 together 62.5%. Volume and value differ: bed_bath_table has the most orders, but watches_gifts earns almost as much from 40% fewer orders.
7. **Credit cards account for 78.5% of payment value**, with 3.5 installments on average. Boleto is used in nearly 1 in 5 orders, reaching customers without credit cards.

## Data

- **Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle (license CC BY-NC-SA 4.0). The data itself is not included in this repo.
- **8 tables, 550,000+ rows:** orders, customers, order items, payments, reviews, products, sellers, category translation.

### Data quality decisions

| Finding | Decision |
|---|---|
| 2016 is incomplete (4 orders in Sep, none in Nov, 1 in Dec) | Excluded |
| Sep–Oct 2018 is incomplete (data cutoff) | Excluded |
| **Analysis window** | **Jan 2017 – Aug 2018: 96,211 delivered orders** |
| 8 delivered orders without a delivery date (0.008%) | Excluded from delivery analysis |
| 610 products without a category (1.9%) | Labelled "unknown" |
| Each order has a new `customer_id` | Used `customer_unique_id` to count real customers |

Excluding the incomplete months removed only 267 delivered orders (0.3%).

## Repository structure

| File | What it does |
|---|---|
| `01_create_tables.sql` | Creates the 8 tables and checks row counts after import |
| `02_exploration.sql` | Explores the data: statuses, date range, monthly volume, joins, missing values |
| `03_analysis.sql` | Answers the business questions (revenue, categories, delivery vs reviews, states, retention, payments) |
| `04_dashboard_views.sql` | Saves the key queries as SQL views that feed the Power BI dashboard |
| `olist_dashboard.pbix` | The Power BI dashboard (open with Power BI Desktop) |
| `dashboard_*.png` | Screenshots of the two dashboard pages |

## SQL techniques used

Multi-table `JOIN` and `LEFT JOIN`, `GROUP BY` / `HAVING`, aggregations (`SUM`, `AVG`, `COUNT DISTINCT`), `CASE` expressions, CTEs (`WITH`), window functions (`SUM() OVER ()`), date arithmetic and `DATE_TRUNC`, `COALESCE`, NULL handling, and SQL views as a clean data layer for Power BI.

## How to run it

1. Install PostgreSQL and create a database called `olist`
2. Run `01_create_tables.sql` (the `CREATE TABLE` part)
3. Import each CSV from Kaggle into its table (header on, comma-separated)
4. Run the row-count check at the end of `01_create_tables.sql`
5. Run the queries in `02_exploration.sql` and `03_analysis.sql`
6. Run `04_dashboard_views.sql` to create the views
7. Open `olist_dashboard.pbix` in Power BI Desktop (to refresh it, connect to your own PostgreSQL server)

## Author

**Arshi Zabeen Khan**, MSc Data Science student, Berlin · [LinkedIn](https://www.linkedin.com/in/arshi-zabeen-khan-27487a215/) · [GitHub](https://github.com/arshizk)
