
-- Stage B - Constraints
-- Airport Commercial Database

-- Constraint 1:
-- Selling price must be greater than zero.
ALTER TABLE StoreProducts
ADD CONSTRAINT chk_selling_price_positive
CHECK (SellingPrice > 0);

-- Constraint 2:
-- Product name cannot be empty or contain only spaces.
ALTER TABLE Products
ADD CONSTRAINT chk_product_name_not_blank
CHECK (LENGTH(TRIM(Product_Name)) > 0);

-- Constraint 3:
-- Sale item line number must be positive.
ALTER TABLE SaleItems
ADD CONSTRAINT chk_line_number_positive
CHECK (LineNumber > 0);