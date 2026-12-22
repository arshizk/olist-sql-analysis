-- =====================================================================
-- Olist E-commerce Analysis | Step 4: views for the Power BI dashboard
-- A VIEW is a saved query that behaves like a table. Power BI reads these
-- views instead of the raw tables, so all the logic stays in SQL.
-- CREATE OR REPLACE means this file is safe to run again after changes.
-- Analysis window everywhere: delivered orders, Jan 2017 - Aug 2018.
-- =====================================================================


-- View 1: headline KPIs (one row) for the KPI cards
CREATE OR REPLACE VIEW v_kpis AS
WITH base AS (
    SELECT o.order_id,
           o.order_delivered_customer_date,
           o.order_estimated_delivery_date,
           c.customer_unique_id
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
),
order_values AS (
    SELECT oi.order_id, SUM(oi.price) AS order_value
    FROM order_items oi
    JOIN base b ON oi.order_id = b.order_id
    GROUP BY oi.order_id
),
customer_counts AS (
    SELECT customer_unique_id, COUNT(*) AS orders
    FROM base
    GROUP BY customer_unique_id
)
SELECT
    (SELECT ROUND(SUM(order_value), 2) FROM order_values)          AS total_revenue,
    (SELECT COUNT(*) FROM base)                                     AS delivered_orders,
    (SELECT ROUND(AVG(order_value), 2) FROM order_values)          AS avg_order_value,
    (SELECT ROUND(100.0 * AVG(CASE WHEN order_delivered_customer_date::date
                                        > order_estimated_delivery_date::date
                                   THEN 1 ELSE 0 END), 1)
       FROM base
      WHERE order_delivered_customer_date IS NOT NULL)              AS late_delivery_pct,
    (SELECT ROUND(AVG(r.review_score), 2)
       FROM reviews r JOIN base b ON r.order_id = b.order_id)       AS avg_review_score,
    (SELECT ROUND(100.0 * AVG(CASE WHEN orders > 1 THEN 1 ELSE 0 END), 1)
       FROM customer_counts)                                        AS repeat_customer_pct;


-- View 2: revenue per month (from Query 10) for the line chart
CREATE OR REPLACE VIEW v_monthly_revenue AS
SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
       COUNT(DISTINCT o.order_id)                             AS orders,
       ROUND(SUM(oi.price), 2)                                AS revenue,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2)   AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
GROUP BY 1;


-- View 3: revenue per product category (from Query 11), all categories
CREATE OR REPLACE VIEW v_category_revenue AS
SELECT COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown')                AS category,
       COUNT(DISTINCT o.order_id)         AS orders,
       ROUND(SUM(oi.price), 2)            AS revenue
FROM orders o
JOIN order_items oi  ON o.order_id = oi.order_id
JOIN products p      ON oi.product_id = p.product_id
LEFT JOIN category_translation t
                     ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
GROUP BY 1;


-- View 4: review score by days late (from Query 13)
CREATE OR REPLACE VIEW v_delivery_lateness AS
WITH delivery AS (
    SELECT o.order_delivered_customer_date::date
           - o.order_estimated_delivery_date::date AS days_late,
           r.review_score
    FROM orders o
    JOIN reviews r ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT CASE
           WHEN days_late <= 0  THEN '1. on time'
           WHEN days_late <= 3  THEN '2. 1-3 days late'
           WHEN days_late <= 7  THEN '3. 4-7 days late'
           WHEN days_late <= 14 THEN '4. 8-14 days late'
           ELSE                      '5. more than 14 days late'
       END                                         AS lateness,
       COUNT(*)                                    AS reviews,
       ROUND(AVG(review_score), 2)                 AS avg_review_score,
       ROUND(100.0 * SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END)
             / COUNT(*), 1)                        AS bad_review_pct
FROM delivery
GROUP BY 1;


-- View 5: delivery performance per state (from Query 14), all states
CREATE OR REPLACE VIEW v_state_delivery AS
SELECT c.customer_state,
       COUNT(*)                                          AS delivered_orders,
       SUM(CASE WHEN o.order_delivered_customer_date::date
                     > o.order_estimated_delivery_date::date
                THEN 1 ELSE 0 END)                       AS late_orders,
       ROUND(100.0 * SUM(CASE WHEN o.order_delivered_customer_date::date
                                   > o.order_estimated_delivery_date::date
                              THEN 1 ELSE 0 END)
             / COUNT(*), 1)                              AS late_pct,
       ROUND(AVG(o.order_delivered_customer_date::date
                 - o.order_purchase_timestamp::date), 1) AS avg_delivery_days
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state;


-- Check: each view should return rows
SELECT * FROM v_kpis;
-- SELECT * FROM v_monthly_revenue ORDER BY order_month;      -- 20 rows
-- SELECT * FROM v_category_revenue ORDER BY revenue DESC;    -- ~70 rows
-- SELECT * FROM v_delivery_lateness ORDER BY lateness;       -- 5 rows
-- SELECT * FROM v_state_delivery ORDER BY late_pct DESC;     -- 27 rows
