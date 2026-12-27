-- =====================================================================
-- 05c_cohort_retention.sql
--
-- WHY:        A "cohort" is a group of customers who made their first
--             order in the same month. Following each group over time
--             shows how many come back 1, 2, 3... months later. This is
--             the standard way to measure customer loyalty.
-- HOW:        1. Find each customer's first order month (their cohort).
--             2. For every later order, count how many months after the
--                first order it happened (month_number).
--             3. Count customers per cohort and month_number, and divide
--                by the cohort size to get the % retained.
--             Only cohorts with at least 100 customers and the first 12
--             months are kept.
-- USED LATER: Becomes the cohort heatmap on the dashboard, and shows why
--             customer lifetime value (CLTV) is low for most customers.
-- =====================================================================

WITH customer_months AS (
  SELECT customer_unique_id,
         DATE_TRUNC(DATE(purchase_ts), MONTH) AS order_month
  FROM `delivery-intel-516705.olist.orders_master`
),
first_order AS (
  SELECT customer_unique_id, MIN(order_month) AS cohort_month
  FROM customer_months
  GROUP BY customer_unique_id
),
cohort_size AS (
  SELECT cohort_month, COUNT(*) AS cohort_size
  FROM first_order
  GROUP BY cohort_month
),
activity AS (
  SELECT f.cohort_month,
         DATE_DIFF(c.order_month, f.cohort_month, MONTH) AS month_number,
         COUNT(DISTINCT c.customer_unique_id)            AS n_customers
  FROM customer_months c
  JOIN first_order f ON c.customer_unique_id = f.customer_unique_id
  GROUP BY f.cohort_month, month_number
)
SELECT
  a.cohort_month,
  s.cohort_size,
  a.month_number,
  a.n_customers,
  ROUND(100 * a.n_customers / s.cohort_size, 2) AS pct_retained
FROM activity a
JOIN cohort_size s ON a.cohort_month = s.cohort_month
WHERE a.month_number <= 12
  AND s.cohort_size >= 100
ORDER BY a.cohort_month, a.month_number;
