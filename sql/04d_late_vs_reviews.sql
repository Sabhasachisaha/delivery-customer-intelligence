-- =====================================================================
-- 04d_late_vs_reviews.sql
--
-- WHY:        This is the key business question: do late deliveries make
--             customers unhappy? If yes, delays cost more than one order,
--             because unhappy customers may not come back.
-- HOW:        Put each order into a group by how early or late it arrived,
--             then compare the average review score and the share of bad
--             (1-2 star) and 5-star reviews in each group.
-- USED LATER: This finding is the main reason to build the late-delivery
--             model (Step 9) and is tested properly in the Experiment Lab
--             project.
-- =====================================================================

SELECT
  CASE
    WHEN days_late <= -10 THEN '1. 10+ days early'
    WHEN days_late <= 0   THEN '2. On time (0-9 days early)'
    WHEN days_late <= 3   THEN '3. 1-3 days late'
    WHEN days_late <= 7   THEN '4. 4-7 days late'
    ELSE                       '5. 8+ days late'
  END                                                         AS delivery_group,
  COUNT(*)                                                    AS n_orders,
  ROUND(AVG(review_score), 2)                                 AS avg_review_score,
  ROUND(100 * COUNTIF(review_score <= 2) / COUNT(*), 1)       AS pct_bad_reviews,   -- 1-2 stars
  ROUND(100 * COUNTIF(review_score = 5)  / COUNT(*), 1)       AS pct_5_star
FROM `delivery-intel-516705.olist.orders_master`
WHERE review_score IS NOT NULL
GROUP BY delivery_group
ORDER BY delivery_group;
