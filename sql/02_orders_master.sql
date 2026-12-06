-- =====================================================================
-- 02_orders_master.sql
--
-- WHY:        The raw data is spread over many tables. Without one clean
--             table, every question needs big joins, which are slow and
--             easy to get wrong.
-- HOW:        1. Shrink order_items, payments and reviews to ONE row per
--                order (so an order with 3 items isn't counted 3 times).
--             2. Join them onto orders (order_id) and customers (customer_id).
--             3. Add new columns: delivery_days, promised_days, days_late,
--                is_late.
--             4. Keep only delivered orders.
-- USED LATER: Feeds every later step: delivery metrics, segments, CLTV,
--             the late-delivery model and the dashboard.
--
-- Result:     One row per delivered order (about 96,000 rows).
-- =====================================================================

CREATE OR REPLACE TABLE `delivery-intel-516705.olist.orders_master` AS

-- Items: one row per order
WITH items AS (
  SELECT order_id,
         COUNT(*)                  AS n_items,       -- number of items in the order
         COUNT(DISTINCT seller_id) AS n_sellers,     -- number of different sellers
         SUM(price)                AS items_value,   -- total product price
         SUM(freight_value)        AS freight_value, -- total shipping cost
         ANY_VALUE(seller_id)      AS seller_id      -- one seller (most orders have one)
  FROM `delivery-intel-516705.olist.order_items`
  GROUP BY order_id
),

-- Payments: one row per order
pay AS (
  SELECT order_id,
         SUM(payment_value)        AS payment_value, -- total paid
         MAX(payment_installments) AS installments,  -- number of installments
         -- main payment method = the one with the biggest amount
         ARRAY_AGG(payment_type ORDER BY payment_value DESC LIMIT 1)[OFFSET(0)] AS payment_type
  FROM `delivery-intel-516705.olist.payments`
  GROUP BY order_id
),

-- Reviews: one row per order (a few orders have more than one review)
rev AS (
  SELECT order_id, AVG(review_score) AS review_score
  FROM `delivery-intel-516705.olist.reviews`
  GROUP BY order_id
)

SELECT
  o.order_id,
  c.customer_unique_id,   -- the same person across many orders
  c.customer_city,
  c.customer_state,
  o.order_purchase_timestamp      AS purchase_ts,
  o.order_delivered_customer_date AS delivered_ts,
  o.order_estimated_delivery_date AS estimated_ts,

  -- New delivery columns
  DATE_DIFF(DATE(o.order_delivered_customer_date), DATE(o.order_purchase_timestamp), DAY)      AS delivery_days, -- how long it took
  DATE_DIFF(DATE(o.order_estimated_delivery_date), DATE(o.order_purchase_timestamp), DAY)      AS promised_days, -- what was promised
  DATE_DIFF(DATE(o.order_delivered_customer_date), DATE(o.order_estimated_delivery_date), DAY) AS days_late,     -- negative = early
  DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)                AS is_late,       -- TRUE / FALSE

  i.n_items, i.n_sellers, i.items_value, i.freight_value, i.seller_id,
  p.payment_value, p.payment_type, p.installments,
  r.review_score

FROM `delivery-intel-516705.olist.orders` o
JOIN      `delivery-intel-516705.olist.customers` c ON o.customer_id = c.customer_id
LEFT JOIN items i ON o.order_id = i.order_id
LEFT JOIN pay   p ON o.order_id = p.order_id
LEFT JOIN rev   r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;
