-- =====================================================================
-- 01b_explore_joins.sql
--
-- WHY:        See how the tables connect before building anything big.
-- HOW:        Follow a few orders across 3 tables using shared ID columns:
--               orders.customer_id = customers.customer_id
--               orders.order_id    = order_items.order_id
--             Each result row combines the customer's city (customers),
--             the order date (orders) and the product + price (order_items).
-- USED LATER: The same joins are used to build the master table (step 2).
-- =====================================================================

SELECT
  o.order_id,
  c.customer_city,              -- from customers
  o.order_purchase_timestamp,   -- from orders
  i.product_id,                 -- from order_items
  i.seller_id,
  i.price
FROM `delivery-intel-516705.olist.orders` o
JOIN `delivery-intel-516705.olist.customers`   c ON o.customer_id = c.customer_id
JOIN `delivery-intel-516705.olist.order_items` i ON o.order_id    = i.order_id
LIMIT 5;
