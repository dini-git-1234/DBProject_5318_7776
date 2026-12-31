-- Stage C: Migration and integration
-- Target: AirportIntegratedDB (PostgreSQL)
-- Prerequisite: restore both original database backups into the target database.
-- Run once on a fresh restored copy, NOT on the already integrated database.
-- Existing tables and their data are retained; no tables are recreated.

BEGIN;

-- 1. Link commercial customers to passengers.
ALTER TABLE Customers ADD COLUMN passport_number VARCHAR(50);
ALTER TABLE Customers ADD CONSTRAINT uq_customers_passport UNIQUE (passport_number);
ALTER TABLE Customers ADD CONSTRAINT fk_customers_passenger
    FOREIGN KEY (passport_number) REFERENCES Passenger(passport_number);

-- The source datasets have no matching identities. Pair 350 synthetic
-- passenger-type customers with 350 passengers in deterministic key order.
-- Align customer names with the selected passenger records.
WITH RankedCustomers AS (
    SELECT customer_id, ROW_NUMBER() OVER (ORDER BY customer_id) AS rn
    FROM Customers WHERE customertype = 'Passenger'
), RankedPassengers AS (
    SELECT passport_number, first_name, last_name,
           ROW_NUMBER() OVER (ORDER BY passport_number) AS rn
    FROM Passenger
)
UPDATE Customers AS c
SET passport_number = p.passport_number,
    firstname = p.first_name,
    lastname = p.last_name
FROM RankedCustomers AS rc
JOIN RankedPassengers AS p ON rc.rn = p.rn
WHERE c.customer_id = rc.customer_id AND rc.rn <= 350;

-- 2. Make flight association optional and remove unmatched legacy IDs.
ALTER TABLE Sales ALTER COLUMN flight_id_fk DROP NOT NULL;
UPDATE Sales AS s SET flight_id_fk = NULL
WHERE NOT EXISTS (
    SELECT 1 FROM Flight AS f WHERE f.flight_id = s.flight_id_fk
);
ALTER TABLE Sales ADD CONSTRAINT fk_sales_flight
    FOREIGN KEY (flight_id_fk) REFERENCES Flight(flight_id);

-- 3. Adapt 200 existing synthetic completed sales to confirmed tickets.
-- Keep all sale IDs, customers, stores, items and monetary amounts unchanged.
-- Move selected sale timestamps to two hours before departure.
WITH SelectedSales AS (
    SELECT s.sale_id, t.flight_id,
           f.departure_date + f.departure_time - INTERVAL '2 hours' AS NewSaleDateTime
    FROM Sales AS s
    JOIN Customers AS c ON s.customer_id = c.customer_id
    JOIN Ticket AS t ON c.passport_number = t.passport_number
    JOIN Flight AS f ON t.flight_id = f.flight_id
    WHERE t.ticket_status = 'Confirmed'
      AND f.flight_status IN ('On Time', 'Scheduled', 'Delayed', 'Departed')
      AND s.SaleStatus = 'Completed'
    ORDER BY s.sale_id
    LIMIT 200
)
UPDATE Sales AS s
SET flight_id_fk = ss.flight_id, SaleDateTime = ss.NewSaleDateTime
FROM SelectedSales AS ss WHERE s.sale_id = ss.sale_id;

-- 4. Validate migration before committing.
DO $$
BEGIN
    IF (SELECT COUNT(*) FROM Customers WHERE passport_number IS NOT NULL) <> 350
       OR (SELECT COUNT(*) FROM Sales) <> 20000
       OR (SELECT COUNT(*) FROM SaleItems) <> 40000
       OR (SELECT COUNT(*) FROM Sales WHERE flight_id_fk IS NOT NULL) <> 200 THEN
        RAISE EXCEPTION 'Unexpected migration counts';
    END IF;
    IF EXISTS (
        SELECT 1 FROM Sales AS s
        JOIN Customers AS c ON s.customer_id = c.customer_id
        WHERE s.flight_id_fk IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM Ticket AS t
            JOIN Flight AS f ON t.flight_id = f.flight_id
            JOIN Stores AS st ON st.store_id = s.store_id
            WHERE t.passport_number = c.passport_number
              AND t.flight_id = s.flight_id_fk
              AND t.ticket_status = 'Confirmed'
              AND f.flight_status IN ('On Time', 'Scheduled', 'Delayed', 'Departed')
              AND s.SaleDateTime BETWEEN f.departure_date + f.departure_time - INTERVAL '24 hours'
                                    AND f.departure_date + f.departure_time
              AND s.SaleDateTime::date >= t.booking_date
              AND s.SaleDateTime::date >= st.opening_date
        )
    ) THEN
        RAISE EXCEPTION 'Invalid sale-to-flight association';
    END IF;
END $$;
COMMIT;

-- 5. Report integration results.
SELECT COUNT(*) AS TotalSales,
       COUNT(flight_id_fk) AS SalesWithFlight,
       COUNT(*) - COUNT(flight_id_fk) AS SalesWithoutFlight
FROM Sales;

SELECT CASE WHEN c.passport_number IS NULL THEN 'Without Passport'
            WHEN s.flight_id_fk IS NULL THEN 'With Passport, Without Flight'
            ELSE 'With Passport and Flight' END AS SaleType,
       COUNT(*) AS TotalSales
FROM Sales AS s JOIN Customers AS c ON s.customer_id = c.customer_id
GROUP BY 1;

-- Future stage: automatic flight selection and cross-table enforcement.
-- Foreign keys alone do not enforce passenger-ticket-flight consistency
-- for future changes. The validation above checks migration-time data only.
