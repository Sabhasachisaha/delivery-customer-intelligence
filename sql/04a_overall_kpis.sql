-- =====================================================================
-- 04a_overall_kpis.sql
--
-- WHY:        Give the big picture first: how big is the business, and
--             how well does it deliver? These are the headline numbers a
--             manager would ask for before anything else.
-- HOW:        One row of KPIs (key performance indicators) calculated
--             over the whole orders_master table, plus the share of
--             customers who ordered more than once.
-- USED LATER: These become the KPI cards at the top of the dashboard,
--             and the "repeat customer" rate explains why CLTV and
--             segments matter.
-- =====================================================================

WITH kpis AS (
  SELECT
    MIN(DATE(purchase_ts))                            AS first_order_date,
    MAX(DATE(purchase_ts))                            AS last_order_date,
    COUNT(*)                                          AS n_orders,
    COUNT(DISTINCT customer_unique_id)                AS n_customers,
    ROUND(SUM(payment_value))                         AS total_revenue_brl,      -- Brazilian reais
    ROUND(AVG(payment_value), 2)                      AS avg_order_value_brl,
    ROUND(100 * AVG(CAST(is_late AS INT64)), 1)       AS pct_late,
    ROUND(AVG(delivery_days), 1)                      AS avg_delivery_days,
    ROUND(AVG(promised_days), 1)                      AS avg_promised_days,
    ROUND(AVG(IF(is_late, days_late, NULL)), 1)       AS avg_days_late_when_late,
    ROUND(AVG(review_score), 2)                       AS avg_review_score
  FROM `delivery-intel-516705.olist.orders_master`
),

-- How many customers came back for a second order?
repeat_rate AS (
  SELECT ROUND(100 * COUNTIF(n_orders > 1) / COUNT(*), 1) AS pct_repeat_customers
  FROM (
    SELECT customer_unique_id, COUNT(*) AS n_orders
    FROM `delivery-intel-516705.olist.orders_master`
    GROUP BY customer_unique_id
  )
)

SELECT *
FROM kpis
CROSS JOIN repeat_rate;
