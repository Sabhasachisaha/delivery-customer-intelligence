-- =====================================================================
-- 05a_order_funnel.sql
--
-- WHY:        Every order passes through the same steps: placed ->
--             approved (payment OK) -> handed to the carrier -> delivered.
--             A funnel shows how many orders make it through each step,
--             and where they drop out.
-- HOW:        Uses the raw orders table (ALL orders, not just delivered
--             ones), counts how many orders reached each step, and shows
--             each step as a % of all placed orders. UNION ALL stacks the
--             steps into rows so they read like a funnel.
-- USED LATER: Becomes the funnel chart on the dashboard.
-- =====================================================================

WITH f AS (
  SELECT
    COUNT(*)                                          AS placed,
    COUNTIF(order_approved_at IS NOT NULL)            AS approved,
    COUNTIF(order_delivered_carrier_date IS NOT NULL) AS shipped,
    COUNTIF(order_delivered_customer_date IS NOT NULL) AS delivered
  FROM `delivery-intel-516705.olist.orders`
)
SELECT '1. Placed' AS step, placed AS n_orders, 100.0 AS pct_of_placed FROM f
UNION ALL
SELECT '2. Approved (payment OK)', approved, ROUND(100 * approved / placed, 2) FROM f
UNION ALL
SELECT '3. Handed to carrier', shipped, ROUND(100 * shipped / placed, 2) FROM f
UNION ALL
SELECT '4. Delivered to customer', delivered, ROUND(100 * delivered / placed, 2) FROM f
ORDER BY step;
