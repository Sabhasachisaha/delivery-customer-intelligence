-- =====================================================================
-- 05e_late_first_order_repeat.sql
--
-- WHY:        Step 4d showed that late orders get bad reviews. The next
--             question: if a customer's FIRST order arrives late, are they
--             less likely to order again? This links delivery problems to
--             lost customers.
-- HOW:        1. Find each customer's first order (ROW_NUMBER by date).
--             2. Count each customer's total orders.
--             3. Compare customers whose first order was late vs. on time:
--                their first review and the % who ordered again.
--             Only first orders before June 2018 are used, so every
--             customer had at least about 3 months to come back.
--             Note: this shows a link, not proof that lateness CAUSES
--             customers to leave. That is tested in the Experiment Lab
--             project.
-- USED LATER: Supports the business case for the late-delivery model
--             (Step 9) and feeds the CLTV analysis (Step 8).
-- =====================================================================

WITH ranked AS (
  SELECT
    customer_unique_id,
    is_late,
    review_score,
    purchase_ts,
    ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts) AS order_rank,
    COUNT(*)     OVER (PARTITION BY customer_unique_id)                      AS n_orders
  FROM `delivery-intel-516705.olist.orders_master`
)
SELECT
  IF(is_late, 'First order late', 'First order on time')  AS first_delivery,
  COUNT(*)                                                AS n_customers,
  ROUND(AVG(review_score), 2)                             AS avg_first_review,
  ROUND(100 * COUNTIF(n_orders > 1) / COUNT(*), 2)        AS pct_ordered_again
FROM ranked
WHERE order_rank = 1
  AND purchase_ts < TIMESTAMP('2018-06-01')
GROUP BY first_delivery
ORDER BY first_delivery;
