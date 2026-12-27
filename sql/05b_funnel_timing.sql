-- =====================================================================
-- 05b_funnel_timing.sql
--
-- WHY:        When an order is late, which step is slow? Approving the
--             payment, the seller handing it to the carrier, or the
--             carrier's trip to the customer? This shows where the time
--             goes, so the business knows who to fix: sellers or carriers.
-- HOW:        For delivered orders, measures the time spent in each step
--             and compares late orders with on-time orders.
--             Rows with impossible dates (for example, handed to the
--             carrier before the payment was approved) are left out.
-- USED LATER: The time for each step becomes a feature idea for the
--             late-delivery model, and a chart on the dashboard.
-- =====================================================================

SELECT
  IF(DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date),
     'Late', 'On time')                                                                     AS delivery_result,
  COUNT(*)                                                                                  AS n_orders,
  ROUND(AVG(TIMESTAMP_DIFF(order_approved_at, order_purchase_timestamp, MINUTE)) / 60, 1)   AS hours_to_approve,
  ROUND(AVG(TIMESTAMP_DIFF(order_delivered_carrier_date, order_approved_at, HOUR)) / 24, 1) AS days_seller_to_carrier,
  ROUND(AVG(TIMESTAMP_DIFF(order_delivered_customer_date, order_delivered_carrier_date, HOUR)) / 24, 1) AS days_carrier_to_customer,
  ROUND(AVG(TIMESTAMP_DIFF(order_delivered_customer_date, order_purchase_timestamp, HOUR)) / 24, 1)     AS total_days
FROM `delivery-intel-516705.olist.orders`
WHERE order_status = 'delivered'
  AND order_approved_at             IS NOT NULL
  AND order_delivered_carrier_date  IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL
  AND order_delivered_carrier_date  >= order_approved_at              -- remove impossible dates
  AND order_delivered_customer_date >= order_delivered_carrier_date
GROUP BY delivery_result
ORDER BY delivery_result;
