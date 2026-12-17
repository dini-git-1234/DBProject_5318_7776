-- Airport Commercial Hub | Queries.sql
-- PostgreSQL 19 | AirportCommercialDB
-- Eight SELECT reports; SELECT 1-4 each have two equivalent formulations.
-- Execute individual SELECT statements in pgAdmin Query Tool.

------------------------------------------------------------
-- SELECT 1A + 1B: Customers whose total spending is above
-- the average spending per customer.
-- Two equivalent approaches: CTE and nested subquery.
------------------------------------------------------------

-- 1A. CTE approach: calculate each customer's total once,
-- then compare each total with the average of those totals.
WITH customer_totals AS (
    SELECT
        c.Customer_ID,
        c.FirstName,
        c.LastName,
        c.CustomerType,
        COUNT(DISTINCT s.Sale_ID) AS NumberOfSales,
        COALESCE(SUM(si.Quantity * si.UnitPriceAtSale), 0) AS TotalSpent
    FROM Customers AS c
    LEFT JOIN Sales AS s
        ON s.Customer_ID = c.Customer_ID
       AND s.SaleStatus = 'Completed'
    LEFT JOIN SaleItems AS si
        ON si.Sale_ID = s.Sale_ID
    GROUP BY
        c.Customer_ID, c.FirstName, c.LastName, c.CustomerType
)
SELECT
    Customer_ID,
    FirstName,
    LastName,
    CustomerType,
    NumberOfSales,
    TotalSpent
FROM customer_totals
WHERE TotalSpent > (SELECT AVG(TotalSpent) FROM customer_totals)
ORDER BY TotalSpent DESC;


-- 1B. Nested-subquery approach: calculate the average customer
-- spending in a derived table inside HAVING.
SELECT
    c.Customer_ID,
    c.FirstName,
    c.LastName,
    c.CustomerType,
    COUNT(DISTINCT s.Sale_ID) AS NumberOfSales,
    COALESCE(SUM(si.Quantity * si.UnitPriceAtSale), 0) AS TotalSpent
FROM Customers AS c
LEFT JOIN Sales AS s
    ON s.Customer_ID = c.Customer_ID
   AND s.SaleStatus = 'Completed'
LEFT JOIN SaleItems AS si
    ON si.Sale_ID = s.Sale_ID
GROUP BY
    c.Customer_ID, c.FirstName, c.LastName, c.CustomerType
HAVING COALESCE(SUM(si.Quantity * si.UnitPriceAtSale), 0) > (
    SELECT AVG(customer_spending)
    FROM (
        SELECT
            c2.Customer_ID,
            COALESCE(SUM(si2.Quantity * si2.UnitPriceAtSale), 0) AS customer_spending
        FROM Customers AS c2
        LEFT JOIN Sales AS s2
            ON s2.Customer_ID = c2.Customer_ID
           AND s2.SaleStatus = 'Completed'
        LEFT JOIN SaleItems AS si2
            ON si2.Sale_ID = s2.Sale_ID
        GROUP BY c2.Customer_ID
    ) AS customer_averages
)
ORDER BY TotalSpent DESC;


------------------------------------------------------------
-- SELECT 2A + 2B: Store sales summary for November 2026.
-- Same result, but two different date filters.
------------------------------------------------------------

-- 2A. Recommended date-range filter.
-- A normal index on SaleDateTime can be used for the range.
SELECT
    st.Store_ID,
    st.StoreName,
    st.Terminal,
    EXTRACT(YEAR FROM s.SaleDateTime)::INTEGER AS SaleYear,
    EXTRACT(MONTH FROM s.SaleDateTime)::INTEGER AS SaleMonth,
    COUNT(DISTINCT s.Sale_ID) AS NumberOfSales,
    SUM(si.Quantity) AS ItemsSold,
    SUM(si.Quantity * si.UnitPriceAtSale) AS Revenue
FROM Stores AS st
JOIN Sales AS s
    ON s.Store_ID = st.Store_ID
JOIN SaleItems AS si
    ON si.Sale_ID = s.Sale_ID
WHERE s.SaleDateTime >= TIMESTAMP '2026-11-01 00:00:00'
  AND s.SaleDateTime <  TIMESTAMP '2026-12-01 00:00:00'
  AND s.SaleStatus = 'Completed'
GROUP BY
    st.Store_ID, st.StoreName, st.Terminal,
    EXTRACT(YEAR FROM s.SaleDateTime),
    EXTRACT(MONTH FROM s.SaleDateTime)
ORDER BY Revenue DESC, st.StoreName;


-- 2B. Alternative using EXTRACT in WHERE.
-- Clear to read, but may prevent use of a regular index
-- on SaleDateTime because a function is applied to the column.
SELECT
    st.Store_ID,
    st.StoreName,
    st.Terminal,
    EXTRACT(YEAR FROM s.SaleDateTime)::INTEGER AS SaleYear,
    EXTRACT(MONTH FROM s.SaleDateTime)::INTEGER AS SaleMonth,
    COUNT(DISTINCT s.Sale_ID) AS NumberOfSales,
    SUM(si.Quantity) AS ItemsSold,
    SUM(si.Quantity * si.UnitPriceAtSale) AS Revenue
FROM Stores AS st
JOIN Sales AS s
    ON s.Store_ID = st.Store_ID
JOIN SaleItems AS si
    ON si.Sale_ID = s.Sale_ID
WHERE EXTRACT(YEAR FROM s.SaleDateTime) = 2026
  AND EXTRACT(MONTH FROM s.SaleDateTime) = 11
  AND s.SaleStatus = 'Completed'
GROUP BY
    st.Store_ID, st.StoreName, st.Terminal,
    EXTRACT(YEAR FROM s.SaleDateTime),
    EXTRACT(MONTH FROM s.SaleDateTime)
ORDER BY Revenue DESC, st.StoreName;


------------------------------------------------------------
-- SELECT 3A + 3B: Store summary for stores that made at least
-- one completed sale in November 2026.
-- Two equivalent ways to test existence: EXISTS and IN.
------------------------------------------------------------

-- 3A. EXISTS: correlated subquery.
SELECT
    st.Store_ID,
    st.StoreName,
    st.StoreType,
    st.Terminal,
    COUNT(DISTINCT sp.StoreProduct_ID) AS ProductVariety,
    SUM(sp.StockQuantity) AS TotalStock,
    (
        SELECT COUNT(*)
        FROM Sales AS sx
        WHERE sx.Store_ID = st.Store_ID
          AND sx.SaleStatus = 'Completed'
          AND sx.SaleDateTime >= TIMESTAMP '2026-11-01 00:00:00'
          AND sx.SaleDateTime <  TIMESTAMP '2026-12-01 00:00:00'
    ) AS NumberOfSales
FROM Stores AS st
JOIN StoreProducts AS sp
    ON sp.Store_ID = st.Store_ID
JOIN Products AS p
    ON p.Product_Id = sp.Product_Id
WHERE EXISTS (
    SELECT 1
    FROM Sales AS sx
    WHERE sx.Store_ID = st.Store_ID
      AND sx.SaleStatus = 'Completed'
      AND sx.SaleDateTime >= TIMESTAMP '2026-11-01 00:00:00'
      AND sx.SaleDateTime <  TIMESTAMP '2026-12-01 00:00:00'
)
GROUP BY st.Store_ID, st.StoreName, st.StoreType, st.Terminal
ORDER BY NumberOfSales DESC, st.StoreName;


-- 3B. IN: compare Store_ID with the set of stores returned
-- by the subquery.
SELECT
    st.Store_ID,
    st.StoreName,
    st.StoreType,
    st.Terminal,
    COUNT(DISTINCT sp.StoreProduct_ID) AS ProductVariety,
    SUM(sp.StockQuantity) AS TotalStock,
    (
        SELECT COUNT(*)
        FROM Sales AS sx
        WHERE sx.Store_ID = st.Store_ID
          AND sx.SaleStatus = 'Completed'
          AND sx.SaleDateTime >= TIMESTAMP '2026-11-01 00:00:00'
          AND sx.SaleDateTime <  TIMESTAMP '2026-12-01 00:00:00'
    ) AS NumberOfSales
FROM Stores AS st
JOIN StoreProducts AS sp
    ON sp.Store_ID = st.Store_ID
JOIN Products AS p
    ON p.Product_Id = sp.Product_Id
WHERE st.Store_ID IN (
    SELECT sx.Store_ID
    FROM Sales AS sx
    WHERE sx.SaleStatus = 'Completed'
      AND sx.SaleDateTime >= TIMESTAMP '2026-11-01 00:00:00'
      AND sx.SaleDateTime <  TIMESTAMP '2026-12-01 00:00:00'
)
GROUP BY st.Store_ID, st.StoreName, st.StoreType, st.Terminal
ORDER BY NumberOfSales DESC, st.StoreName;

------------------------------------------------------------
-- SELECT 4A: Products that are running low on stock.
-- Shows store, product, category, stock gap and restock date.
------------------------------------------------------------
SELECT
    st.StoreName,
    st.Terminal,
    p.Product_Id,
    p.Product_Name,
    pc.CategoryName,
    sp.StockQuantity,
    sp.ReorderLevel,
    (sp.ReorderLevel - sp.StockQuantity) AS UnitsBelowReorderLevel,
    sp.LastRestockDate,
    (CURRENT_DATE - sp.LastRestockDate) AS DaysSinceRestock
FROM StoreProducts AS sp
JOIN Stores AS st
    ON st.Store_ID = sp.Store_ID
JOIN Products AS p
    ON p.Product_Id = sp.Product_Id
JOIN ProductCategories AS pc
    ON pc.Category_ID = p.Category_ID
WHERE sp.StockQuantity <= sp.ReorderLevel
  AND p.IsActive = TRUE
ORDER BY UnitsBelowReorderLevel DESC, DaysSinceRestock DESC;


-- SELECT 4B. Alternative formulation of the low-stock report.
-- First isolate the products below their reorder level in a CTE,
-- then join the descriptive tables to display readable names.
WITH low_stock AS (
    SELECT
        StoreProduct_ID,
        Store_ID,
        Product_Id,
        StockQuantity,
        ReorderLevel,
        LastRestockDate
    FROM StoreProducts
    WHERE StockQuantity <= ReorderLevel
)
SELECT
    st.StoreName,
    st.Terminal,
    p.Product_Id,
    p.Product_Name,
    pc.CategoryName,
    ls.StockQuantity,
    ls.ReorderLevel,
    (ls.ReorderLevel - ls.StockQuantity) AS UnitsBelowReorderLevel,
    ls.LastRestockDate,
    (CURRENT_DATE - ls.LastRestockDate) AS DaysSinceRestock
FROM low_stock AS ls
JOIN Stores AS st
    ON st.Store_ID = ls.Store_ID
JOIN Products AS p
    ON p.Product_Id = ls.Product_Id
JOIN ProductCategories AS pc
    ON pc.Category_ID = p.Category_ID
WHERE p.IsActive = TRUE
ORDER BY UnitsBelowReorderLevel DESC, DaysSinceRestock DESC;



------------------------------------------------------------
-- SELECT 5: Top five products by completed-sale revenue.
------------------------------------------------------------
SELECT
    p.Product_ID,
    p.Product_Name,
    pc.CategoryName,
    SUM(si.Quantity) AS TotalUnitsSold,
    SUM(si.Quantity * si.UnitPriceAtSale) AS TotalRevenue
FROM SaleItems AS si
JOIN StoreProducts AS sp ON si.StoreProduct_ID = sp.StoreProduct_ID
JOIN Products AS p ON sp.Product_ID = p.Product_ID
JOIN ProductCategories AS pc ON p.Category_ID = pc.Category_ID
JOIN Sales AS s ON si.Sale_ID = s.Sale_ID
WHERE s.SaleStatus = 'Completed'
GROUP BY p.Product_ID, p.Product_Name, pc.CategoryName
ORDER BY TotalRevenue DESC, p.Product_ID
LIMIT 5;

------------------------------------------------------------
-- SELECT 6: Top five stores by completed-sale revenue.
------------------------------------------------------------
SELECT
    st.Store_ID,
    COUNT(DISTINCT s.Sale_ID) AS TotalSales,
    SUM(si.Quantity) AS TotalUnitsSold,
    SUM(si.Quantity * si.UnitPriceAtSale) AS TotalRevenue
FROM Stores AS st
JOIN Sales AS s ON st.Store_ID = s.Store_ID
JOIN SaleItems AS si ON s.Sale_ID = si.Sale_ID
WHERE s.SaleStatus = 'Completed'
GROUP BY st.Store_ID
ORDER BY TotalRevenue DESC, st.Store_ID
LIMIT 5;

------------------------------------------------------------
-- SELECT 7: Top ten customers by completed purchase count.
------------------------------------------------------------
SELECT
    c.Customer_ID,
    COUNT(DISTINCT s.Sale_ID) AS TotalPurchases,
    SUM(si.Quantity * si.UnitPriceAtSale) AS TotalSpent
FROM Customers AS c
JOIN Sales AS s ON c.Customer_ID = s.Customer_ID
JOIN SaleItems AS si ON s.Sale_ID = si.Sale_ID
WHERE s.SaleStatus = 'Completed'
GROUP BY c.Customer_ID
ORDER BY TotalPurchases DESC, TotalSpent DESC, c.Customer_ID
LIMIT 10;

------------------------------------------------------------
-- SELECT 8: Completed-sale revenue by payment method.
------------------------------------------------------------
SELECT
    s.PaymentMethod,
    COUNT(DISTINCT s.Sale_ID) AS TotalSales,
    SUM(si.Quantity) AS TotalUnitsSold,
    ROUND(SUM(si.Quantity * si.UnitPriceAtSale), 2) AS TotalRevenue
FROM Sales AS s
JOIN SaleItems AS si ON s.Sale_ID = si.Sale_ID
WHERE s.SaleStatus = 'Completed'
GROUP BY s.PaymentMethod
ORDER BY TotalRevenue DESC, s.PaymentMethod;


-- Data modification statements (review and execute individually).
-- Remove the block comment only when intentionally testing modifications.
/*
------------------------------------------------------------
-- DELETE 1: Remove customers who have never made a sale.
-- Safe with the current FK because no Sales row references them.
------------------------------------------------------------
DELETE FROM Customers AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM Sales AS s
    WHERE s.Customer_ID = c.Customer_ID
);


------------------------------------------------------------
-- DELETE 2: Remove products that are inactive and are not
-- offered by any store. Products still referenced by StoreProducts
-- are deliberately not deleted because of the FK constraint.
------------------------------------------------------------
DELETE FROM Products AS p
WHERE p.IsActive = FALSE
  AND NOT EXISTS (
      SELECT 1
      FROM StoreProducts AS sp
      WHERE sp.Product_Id = p.Product_Id
  );


------------------------------------------------------------
-- DELETE 3: Remove categories that do not contain any products.
------------------------------------------------------------
DELETE FROM ProductCategories AS pc
WHERE NOT EXISTS (
    SELECT 1
    FROM Products AS p
    WHERE p.Category_ID = pc.Category_ID
);


------------------------------------------------------------
-- UPDATE 1: Increase selling price by 5% for products in
-- the Electronics category in active stores.
------------------------------------------------------------
UPDATE StoreProducts AS sp
SET SellingPrice = ROUND(sp.SellingPrice * 1.05, 2)
FROM Products AS p
JOIN ProductCategories AS pc
    ON pc.Category_ID = p.Category_ID
WHERE sp.Product_Id = p.Product_Id
  AND pc.CategoryName = 'Electronics'
  AND EXISTS (
      SELECT 1
      FROM Stores AS st
      WHERE st.Store_ID = sp.Store_ID
        AND st.Is_Active = TRUE
  );


------------------------------------------------------------
-- UPDATE 2: Recalculate the reorder level for each store-product
-- using twice the average quantity sold per sale, rounded up.
-- If the product has no sales, use 1 as the minimum reorder level.
------------------------------------------------------------
UPDATE StoreProducts AS sp
SET ReorderLevel = GREATEST(
    1,
    CEIL(COALESCE((
        SELECT AVG(si.Quantity)
        FROM SaleItems AS si
        JOIN Sales AS s
            ON s.Sale_ID = si.Sale_ID
        WHERE si.StoreProduct_ID = sp.StoreProduct_ID
          AND s.SaleStatus = 'Completed'
    ), 0) * 2)::INTEGER
);


------------------------------------------------------------
-- UPDATE 3: Deactivate products that have not been sold
-- during the last 12 months. Products with no sales at all
-- are also deactivated.
------------------------------------------------------------
UPDATE Products AS p
SET IsActive = FALSE
WHERE p.IsActive = TRUE
  AND NOT EXISTS (
      SELECT 1
      FROM StoreProducts AS sp
      JOIN SaleItems AS si
          ON si.StoreProduct_ID = sp.StoreProduct_ID
      JOIN Sales AS s
          ON s.Sale_ID = si.Sale_ID
      WHERE sp.Product_Id = p.Product_Id
        AND s.SaleStatus = 'Completed'
        AND s.SaleDateTime >= CURRENT_TIMESTAMP - INTERVAL '12 months'
  );


------------------------------------------------------------
-- TRANSACTION EXAMPLE:
-- Use this pattern when testing DELETE/UPDATE.
-- Run BEGIN, the DML statement(s), inspect the result,
-- then choose COMMIT (keep) or ROLLBACK (undo).
------------------------------------------------------------
-- BEGIN;
-- UPDATE StoreProducts
-- SET SellingPrice = SellingPrice * 1.05
-- WHERE StoreProduct_ID = 1;
-- SELECT * FROM StoreProducts WHERE StoreProduct_ID = 1;
-- ROLLBACK; -- undo the test
-- -- Or use COMMIT instead of ROLLBACK to save the change.

*/
