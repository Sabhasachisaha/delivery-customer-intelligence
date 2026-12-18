-- =====================================================================
-- 04b_delay_by_state.sql
--
-- WHY:        Late deliveries are rarely spread evenly. Finding WHERE
--             they happen tells the business where to fix logistics first.
-- HOW:        Group orders by the customer's state, then compare the late
--             rate, actual vs. promised delivery time, and review score.
--             States with fewer than 100 orders are left out, because a
--             few orders can give a misleading percentage.
-- USED LATER: Feeds the delay map on the dashboard, and the customer's
--             state becomes a feature in the late-delivery model.
-- =====================================================================

SELECT
  customer_state,
  COUNT(*)                                     AS n_orders,
  ROUND(100 * AVG(CAST(is_late AS INT64)), 1)  AS pct_late,
  ROUND(AVG(delivery_days), 1)                 AS avg_delivery_days,
  ROUND(AVG(promised_days), 1)                 AS avg_promised_days,
  ROUND(AVG(review_score), 2)                  AS avg_review_score
FROM `delivery-intel-516705.olist.orders_master`
GROUP BY customer_state
HAVING COUNT(*) >= 100
ORDER BY pct_late DESC;
