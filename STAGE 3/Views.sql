-- Stage C - Integrated Airport Database
-- Run on AirportIntegratedDB after integration.

-- Commercial department view: sales, customers, stores and optional flights.
CREATE OR REPLACE VIEW CommercialSalesView AS
SELECT
    s.sale_id,
    s.SaleDateTime,
    s.PaymentMethod,
    s.SaleStatus,
    c.customer_id,
    c.FirstName,
    c.LastName,
    c.CustomerType,
    c.passport_number,
    st.StoreName,
    st.Terminal,
    f.flight_id,
    f.destination,
    f.departure_date,
    f.departure_time,
    (
        SELECT SUM(si.Quantity * si.UnitPriceAtSale)
        FROM SaleItems AS si
        WHERE si.sale_id = s.sale_id
    ) AS TotalAmount
FROM Sales AS s
JOIN Customers AS c ON s.customer_id = c.customer_id
JOIN Stores AS st ON s.store_id = st.store_id
LEFT JOIN Flight AS f ON s.flight_id_fk = f.flight_id;

-- Display 10 records from the commercial view.
SELECT *
FROM CommercialSalesView
LIMIT 10;

-- Commercial query 1: revenue by flight destination.
SELECT
    destination,
    COUNT(*) AS TotalSales,
    ROUND(SUM(TotalAmount), 2) AS TotalRevenue,
    ROUND(AVG(TotalAmount), 2) AS AverageSale
FROM CommercialSalesView
WHERE SaleStatus = 'Completed'
  AND flight_id IS NOT NULL
GROUP BY destination
ORDER BY TotalRevenue DESC;

-- Commercial query 2: compare passenger purchases with and without linked flights.
SELECT
    CASE
        WHEN flight_id IS NOT NULL THEN 'With Flight'
        ELSE 'Without Flight'
    END AS PassengerGroup,
    COUNT(*) AS TotalSales,
    ROUND(SUM(TotalAmount), 2) AS TotalRevenue,
    ROUND(AVG(TotalAmount), 2) AS AverageSale
FROM CommercialSalesView
WHERE SaleStatus = 'Completed'
  AND CustomerType = 'Passenger'
GROUP BY 1
ORDER BY AverageSale DESC;

-- Flight department view: passengers, tickets and flights.
CREATE OR REPLACE VIEW v_passenger_flights AS
SELECT
    t.ticket_id,
    p.first_name,
    p.last_name,
    f.flight_id,
    f.destination,
    f.departure_date,
    f.flight_status,
    t.ticket_status,
    t.price
FROM ticket t
JOIN passenger p ON p.passport_number = t.passport_number
JOIN flight f ON f.flight_id = t.flight_id;

-- Display 10 records from the flight view.
SELECT *
FROM v_passenger_flights
LIMIT 10;

-- Flight query 1: confirmed ticket count and revenue per flight.
SELECT
    flight_id,
    destination,
    COUNT(*) AS tickets,
    SUM(price) AS revenue
FROM v_passenger_flights
WHERE ticket_status = 'Confirmed'
GROUP BY flight_id, destination
ORDER BY revenue DESC;

-- Flight query 2: passengers with confirmed tickets on delayed flights.
SELECT
    first_name,
    last_name,
    flight_id,
    destination,
    departure_date
FROM v_passenger_flights
WHERE flight_status = 'Delayed'
  AND ticket_status = 'Confirmed'
ORDER BY departure_date, last_name;
