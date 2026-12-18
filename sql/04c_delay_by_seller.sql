-- =====================================================================
-- 04c_delay_by_seller.sql
--
-- WHY:        Some delays start with the seller (slow packing or handing
--             over to the courier late). Finding the worst sellers shows
--             whether a small group causes a big share of the problem.
-- HOW:        Join orders_master to the sellers table (seller_id) to get
--             each seller's state, then rank sellers with at least 50
--             orders by their late rate.
--             Note: orders_master keeps one seller per order. About 1% of
--             orders have more than one seller, which is small enough to
--             ignore here.
-- USED LATER: Seller state becomes a feature in the late-delivery model,
--             and a "worst sellers" table goes on the dashboard.
-- =====================================================================

SELECT
  m.seller_id,
  s.seller_state,
  COUNT(*)                                       AS n_orders,
  ROUND(100 * AVG(CAST(m.is_late AS INT64)), 1)  AS pct_late,
  ROUND(AVG(m.delivery_days), 1)                 AS avg_delivery_days,
  ROUND(AVG(m.review_score), 2)                  AS avg_review_score
FROM `delivery-intel-516705.olist.orders_master` m
JOIN `delivery-intel-516705.olist.sellers` s
  ON m.seller_id = s.seller_id
GROUP BY m.seller_id, s.seller_state
HAVING COUNT(*) >= 50
ORDER BY pct_late DESC
LIMIT 20;
