
-- ==========================================
-- Stage B - Index.sql
-- Airport Commercial Hub
-- ==========================================

-- Index 1: Sales by date
-- Improves searches for sales in a date range.
CREATE INDEX IF NOT EXISTS idx_sales_datetime
ON Sales (SaleDateTime);

-- Test query
EXPLAIN (ANALYZE, BUFFERS)
SELECT Sale_ID, SaleDateTime, Customer_ID, Store_ID
FROM Sales
WHERE SaleDateTime >= '2026-11-01'
  AND SaleDateTime < '2026-11-08'
ORDER BY SaleDateTime;


-- Index 2: Sales by customer and date
-- Improves customer purchase history searches.
CREATE INDEX IF NOT EXISTS idx_sales_customer_datetime
ON Sales (Customer_ID, SaleDateTime DESC);

-- Test query
EXPLAIN (ANALYZE, BUFFERS)
SELECT Sale_ID, SaleDateTime, Customer_ID, Store_ID
FROM Sales
WHERE Customer_ID = 1
ORDER BY SaleDateTime DESC;


-- Index 3: Sale items by store product
-- Improves searches for sales of a specific product.
CREATE INDEX IF NOT EXISTS idx_saleitems_storeproduct
ON SaleItems (StoreProduct_ID);

-- Test query
EXPLAIN (ANALYZE, BUFFERS)
SELECT Sale_ID, LineNumber, StoreProduct_ID,
       Quantity, UnitPriceAtSale
FROM SaleItems
WHERE StoreProduct_ID = 1
ORDER BY Sale_ID;