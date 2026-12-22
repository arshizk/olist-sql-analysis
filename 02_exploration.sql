SELECT *
FROM Orders
LIMIT 5;

-- Query 2: orders per status
SELECT order_status,
COUNT (*) AS number_of_orders
FROM orders
Group BY order_status
ORDER BY number_of_orders DESC;

-- Query 3: what time duration does the order covers
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;

-- Query 4: how many orders per month?
SELECT DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
COUNT(*) AS number_of_orders
FROM Orders
GROUP BY order_month
ORDER BY order_month;

-- Query 5: delivered orders in our analysis window (Jan 2017 - Aug 2018)
SELECT COUNT(*) AS delivered_orders
FROM orders
WHERE order_status = 'delivered'
AND order_purchase_timestamp >= '2017-01-01'
AND order_purchase_timestamp < '2018-09-01';

-- Query 6: which states order the most? (first JOIN: orders + customers)
SELECT c.customer_state,
COUNT (*) AS number_of_orders
FROM orders o
JOIN customers c 
ON o.customer_id=c.customer_id
WHERE o.order_status = 'delivered'
AND o.order_purchase_timestamp >= '2017-01-01'
AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY c.customer_state
ORDER BY number_of_orders DESC
LIMIT 10;

-- Query 7: follow one order through all tables
SELECT o.order_id,
       o.order_purchase_timestamp,
       c.customer_city,
       c.customer_state,
       oi.order_item_id,
       t.product_category_name_english AS category,
       oi.price,
       oi.freight_value
FROM orders o
JOIN customers c        ON o.customer_id = c.customer_id
JOIN order_items oi     ON o.order_id = oi.order_id
JOIN products p         ON oi.product_id = p.product_id
LEFT JOIN category_translation t
                        ON p.product_category_name = t.product_category_name
WHERE o.order_id = 'e481f51cbdc54678b7cc49136f2d6af7';

-- Query 8: missing values in delivered orders (analysis window)
SELECT COUNT(*)                                     AS delivered_orders,
       COUNT(*) - COUNT(order_approved_at)             AS missing_approved_date,
       COUNT(*) - COUNT(order_delivered_carrier_date)  AS missing_carrier_date,
       COUNT(*) - COUNT(order_delivered_customer_date) AS missing_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp <  '2018-09-01';

  -- Query 8: missing values in delivered orders (analysis window)
SELECT COUNT(*)                                     AS delivered_orders,
       COUNT(*) - COUNT(order_approved_at)             AS missing_approved_date,
       COUNT(*) - COUNT(order_delivered_carrier_date)  AS missing_carrier_date,
       COUNT(*) - COUNT(order_delivered_customer_date) AS missing_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp <  '2018-09-01';

  -- Query 9: products without a category
SELECT COUNT(*)                                AS total_products,
       COUNT(*) - COUNT(product_category_name) AS missing_category
FROM products;