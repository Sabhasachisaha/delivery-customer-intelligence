-- =====================================================================
-- 05d_retention_summary.sql
--
-- WHY:        The full cohort table (05c) has hundreds of rows. This
--             gives one simple answer: on average, what % of new
--             customers come back 1 month later, 2 months later, and so on?
-- HOW:        Combines all cohorts. For each month_number, it only counts
--             cohorts that have had enough time. For example, a cohort that
--             started in July 2018 can't be measured 6 months later,
--             because the data ends in August 2018.
-- USED LATER: The headline retention number for the README and the
--             dashboard, and the reason the CLTV step (Step 8) matters.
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
),
last_month AS (
  SELECT MAX(order_month) AS last_month FROM customer_months
),
-- every cohort x month 1-12, but only where that month is inside the data
grid AS (
  SELECT s.cohort_month, s.cohort_size, m AS month_number
  FROM cohort_size s
  CROSS JOIN UNNEST(GENERATE_ARRAY(1, 12)) AS m
  CROSS JOIN last_month l
  WHERE DATE_ADD(s.cohort_month, INTERVAL m MONTH) <= l.last_month
)
SELECT
  g.month_number,
  COUNT(*)                                AS n_cohorts,
  SUM(g.cohort_size)                      AS customers_tracked,
  SUM(IFNULL(a.n_customers, 0))           AS customers_returned,
  ROUND(100 * SUM(IFNULL(a.n_customers, 0)) / SUM(g.cohort_size), 2) AS pct_returned
FROM grid g
LEFT JOIN activity a
  ON a.cohort_month = g.cohort_month AND a.month_number = g.month_number
GROUP BY g.month_number
ORDER BY g.month_number;
