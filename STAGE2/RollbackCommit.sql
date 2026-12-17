-- Stage B: ROLLBACK and COMMIT
-- Airport Commercial Database
-- Table: StoreProducts

-- =====================================
-- Part 1: ROLLBACK
-- =====================================

-- Show original price
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;

BEGIN;

-- Increase price temporarily
UPDATE StoreProducts
SET SellingPrice = SellingPrice + 10
WHERE StoreProduct_ID = 1;

-- Show price after update
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;

-- Cancel the update
ROLLBACK;

-- Verify original price was restored
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;


-- =====================================
-- Part 2: COMMIT
-- =====================================

-- Show original price
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;

BEGIN;

-- Increase price by 20
UPDATE StoreProducts
SET SellingPrice = SellingPrice + 20
WHERE StoreProduct_ID = 1;

-- Show price after update
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;

-- Save the update
COMMIT;

-- Verify the updated price was saved
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;


-- =====================================
-- Part 3: Restore original price
-- =====================================

BEGIN;

UPDATE StoreProducts
SET SellingPrice = SellingPrice - 20
WHERE StoreProduct_ID = 1;

COMMIT;

-- Verify final price
SELECT StoreProduct_ID, SellingPrice
FROM StoreProducts
WHERE StoreProduct_ID = 1;