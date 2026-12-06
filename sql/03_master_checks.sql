-- =====================================================================
-- 03_master_checks.sql
--
-- WHY:        A join mistake can create duplicate rows or lose data.
--             This catches problems before anything is built on top.
-- HOW:        Count orders and unique customers, and calculate the
--             late-delivery rate, average delivery time and missing values.
-- USED LATER: Gives the first headline numbers (for example, the share of
--             orders that arrive late) and confirms the table is safe to use.
--
-- Expected (roughly): about 96,000 orders, about 93,000 customers,
--                     about 8% late, about 12 days average delivery.
-- =====================================================================

SELECT
  COUNT(*)                                     AS n_orders,
  COUNT(DISTINCT order_id)                     AS n_unique_orders,  -- must equal n_orders (no duplicates)
  COUNT(DISTINCT customer_unique_id)           AS n_customers,
  ROUND(AVG(CAST(is_late AS INT64)) * 100, 1)  AS pct_late,
  ROUND(AVG(delivery_days), 1)                 AS avg_delivery_days,
  COUNTIF(review_score IS NULL)                AS missing_reviews,
  COUNTIF(payment_value IS NULL)               AS missing_payments
FROM `delivery-intel-516705.olist.orders_master`;
