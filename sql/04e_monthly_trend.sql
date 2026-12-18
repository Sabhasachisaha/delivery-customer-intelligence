-- =====================================================================
-- 04e_monthly_trend.sql
--
-- WHY:        See how the business changed over time: did orders grow,
--             and did delivery get better or worse in busy months?
-- HOW:        Group orders by the month they were placed and calculate
--             orders, revenue, late rate and average delivery time.
--             Note: the first months (late 2016) and the last month
--             (Aug-Sep 2018) have very few orders, so read them with care.
-- USED LATER: Becomes the trend chart on the dashboard, and the monthly
--             order counts are the starting point for the Demand
--             Forecast project.
-- =====================================================================

SELECT
  DATE_TRUNC(DATE(purchase_ts), MONTH)          AS order_month,
  COUNT(*)                                      AS n_orders,
  ROUND(SUM(payment_value))                     AS revenue_brl,
  ROUND(100 * AVG(CAST(is_late AS INT64)), 1)   AS pct_late,
  ROUND(AVG(delivery_days), 1)                  AS avg_delivery_days
FROM `delivery-intel-516705.olist.orders_master`
GROUP BY order_month
ORDER BY order_month;
