-- Query 10: monthly revenue (delivered orders, Jan 2017 - Aug 2018)

SELECT DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month,
       COUNT(DISTINCT o.order_id)                       AS orders,
       ROUND(SUM(oi.price), 2)                          AS revenue,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
GROUP BY order_month
ORDER BY order_month;

-- Query 11: top 10 product categories by revenue
SELECT COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown')                       AS category,
       COUNT(DISTINCT o.order_id)                AS orders,
       ROUND(SUM(oi.price), 2)                   AS revenue,
       ROUND(100.0 * SUM(oi.price)
             / SUM(SUM(oi.price)) OVER (), 1)    AS revenue_share_pct
FROM orders o
JOIN order_items oi  ON o.order_id = oi.order_id
JOIN products p      ON oi.product_id = p.product_id
LEFT JOIN category_translation t
                     ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;

-- Query 12: do late deliveries lead to worse reviews?
SELECT CASE
           WHEN o.order_delivered_customer_date::date
                <= o.order_estimated_delivery_date::date
           THEN 'on time'
           ELSE 'late'
       END                                            AS delivery_status,
       COUNT(*)                                       AS reviews,
       ROUND(AVG(r.review_score), 2)                  AS avg_review_score,
       ROUND(100.0 * SUM(CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END)
             / COUNT(*), 1)                           AS bad_review_pct
FROM orders o
JOIN reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status
ORDER BY delivery_status;

-- Query 13: review score by how many days late the order was
WITH delivery AS (
    SELECT o.order_delivered_customer_date::date
           - o.order_estimated_delivery_date::date  AS days_late,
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
       END                                           AS lateness,
       COUNT(*)                                      AS reviews,
       ROUND(AVG(review_score), 2)                   AS avg_review_score,
       ROUND(100.0 * SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END)
             / COUNT(*), 1)                          AS bad_review_pct
FROM delivery
GROUP BY lateness
ORDER BY lateness;

-- Query 14: late delivery rate and average delivery time by state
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
GROUP BY c.customer_state
HAVING COUNT(*) >= 500
ORDER BY late_pct DESC;

-- Query 15: how many customers order more than once?
WITH customer_orders AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY c.customer_unique_id
)
SELECT CASE
           WHEN orders = 1 THEN '1 order'
           WHEN orders = 2 THEN '2 orders'
           ELSE                 '3+ orders'
       END                                          AS order_count,
       COUNT(*)                                     AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS customer_share_pct
FROM customer_orders
GROUP BY order_count
ORDER BY order_count;

-- Query 16: payment methods - usage, value and installments
SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)                     AS orders,
       ROUND(SUM(p.payment_value), 2)                 AS total_paid,
       ROUND(100.0 * SUM(p.payment_value)
             / SUM(SUM(p.payment_value)) OVER (), 1)  AS value_share_pct,
       ROUND(AVG(p.payment_installments), 1)          AS avg_installments
FROM payments p
JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
GROUP BY p.payment_type
ORDER BY total_paid DESC;