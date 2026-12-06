-- =====================================================================
-- 01_row_counts.sql
--
-- WHY:        Check that all 9 Olist tables uploaded fully before any
--             analysis. A failed upload can silently drop rows.
-- HOW:        Count the rows in each table and stack the counts into one
--             result with UNION ALL, so they're easy to compare.
-- USED LATER: Every later step trusts this data. If a table is missing
--             rows, every result after it would be wrong.
--
-- Expected:   orders 99,441 | customers 99,441 | order_items 112,650 |
--             payments 103,886 | reviews 99,224 | products 32,951 |
--             sellers 3,095 | geolocation 1,000,163 | category_translation 71
-- =====================================================================

SELECT 'orders' AS table_name, COUNT(*) AS n_rows FROM `delivery-intel-516705.olist.orders`
UNION ALL SELECT 'customers', COUNT(*) FROM `delivery-intel-516705.olist.customers`
UNION ALL SELECT 'order_items', COUNT(*) FROM `delivery-intel-516705.olist.order_items`
UNION ALL SELECT 'payments', COUNT(*) FROM `delivery-intel-516705.olist.payments`
UNION ALL SELECT 'reviews', COUNT(*) FROM `delivery-intel-516705.olist.reviews`
UNION ALL SELECT 'products', COUNT(*) FROM `delivery-intel-516705.olist.products`
UNION ALL SELECT 'sellers', COUNT(*) FROM `delivery-intel-516705.olist.sellers`
UNION ALL SELECT 'geolocation', COUNT(*) FROM `delivery-intel-516705.olist.geolocation`
UNION ALL SELECT 'category_translation', COUNT(*) FROM `delivery-intel-516705.olist.category_translation`;
