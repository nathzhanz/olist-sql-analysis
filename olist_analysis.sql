-- Olist Brazilian E-Commerce: SQL analysis (SQLite)
-- Period: 2016-09 to 2018-10. Revenue = item price only (freight excluded).
-- Dates are stored as text 'YYYY-MM-DD HH:MM:SS'; julianday() is used for date maths.

-- =====================================================================
-- DATA QUALITY CHECKS
-- =====================================================================

-- DQ1: reviews that share a review_id, and orders with more than one review
-- (a review has to be picked per order before joining, or revenue and scores double count)
SELECT COUNT(*) - COUNT(DISTINCT review_id)                                  AS duplicate_review_ids,
       (SELECT COUNT(*) FROM (SELECT order_id FROM order_reviews
                              GROUP BY order_id HAVING COUNT(*) > 1))        AS orders_with_multiple_reviews
FROM order_reviews;

-- DQ2: orders that have no item rows, by status
SELECT o.order_status, COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders_without_items DESC;

-- DQ3: delivered orders with no delivery date
SELECT COUNT(*) AS delivered_without_delivery_date
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- DQ4: products with no category, and categories with no English translation
SELECT (SELECT COUNT(*) FROM products WHERE product_category_name IS NULL) AS products_without_category,
       (SELECT COUNT(DISTINCT p.product_category_name)
        FROM products p
        LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
        WHERE p.product_category_name IS NOT NULL
          AND t.product_category_name IS NULL)                              AS categories_without_translation;

-- =====================================================================
-- Q1. Which product categories bring in the most revenue?
-- =====================================================================
WITH cat AS (
    SELECT COALESCE(t.product_category_name_english, 'unknown') AS category,
           COUNT(DISTINCT i.order_id)                           AS orders,
           ROUND(SUM(i.price), 0)                               AS revenue
    FROM order_items i
    JOIN orders o             ON o.order_id = i.order_id
    JOIN products p           ON p.product_id = i.product_id
    LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT category, orders, revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1)                        AS pct_of_revenue,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC)
             / SUM(revenue) OVER (), 1)                                        AS cumulative_pct
FROM cat
ORDER BY revenue DESC
LIMIT 10;

-- =====================================================================
-- Q2. How did monthly orders and revenue grow? (full months only)
-- =====================================================================
WITH monthly AS (
    SELECT SUBSTR(o.order_purchase_timestamp, 1, 7) AS month,
           COUNT(DISTINCT o.order_id)               AS orders,
           ROUND(SUM(i.price), 0)                   AS revenue
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND SUBSTR(o.order_purchase_timestamp, 1, 7) BETWEEN '2017-01' AND '2018-08'
    GROUP BY 1
)
SELECT month, orders, revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / LAG(revenue) OVER (ORDER BY month), 1) AS revenue_mom_pct
FROM monthly
ORDER BY month;

-- =====================================================================
-- Q3. Where is delivery slow or late? (by customer state)
-- =====================================================================
SELECT c.customer_state                                                    AS state,
       COUNT(*)                                                            AS delivered_orders,
       ROUND(AVG(julianday(o.order_delivered_customer_date)
                 - julianday(o.order_purchase_timestamp)), 1)              AS avg_days_to_deliver,
       ROUND(100.0 * SUM(o.order_delivered_customer_date > o.order_estimated_delivery_date)
             / COUNT(*), 1)                                                AS pct_late
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 500
ORDER BY pct_late DESC;

-- =====================================================================
-- Q4. Does late delivery lower the review score?
-- (one review per order: the most recent one)
-- =====================================================================
WITH last_review AS (
    SELECT order_id, review_score
    FROM (SELECT order_id, review_score,
                 ROW_NUMBER() OVER (PARTITION BY order_id
                                    ORDER BY review_answer_timestamp DESC) AS rn
          FROM order_reviews)
    WHERE rn = 1
)
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'late' ELSE 'on time' END                                  AS delivery,
       COUNT(*)                                                             AS orders,
       ROUND(AVG(r.review_score), 2)                                        AS avg_review_score,
       ROUND(100.0 * SUM(r.review_score <= 2) / COUNT(*), 1)                AS pct_score_1_or_2
FROM orders o
JOIN last_review r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY 1;

-- =====================================================================
-- Q5. How many customers come back? (customer_unique_id, not customer_id)
-- =====================================================================
WITH per_customer AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT COUNT(*)                                                    AS customers,
       SUM(orders > 1)                                             AS repeat_customers,
       ROUND(100.0 * SUM(orders > 1) / COUNT(*), 1)                AS pct_repeat,
       ROUND(100.0 * SUM(CASE WHEN orders > 1 THEN orders ELSE 0 END)
             / SUM(orders), 1)                                     AS pct_orders_from_repeat
FROM per_customer;
