-- TEST 1: Negative payment amount
INSERT INTO payments (order_id, amount, payment_method, payment_status)
SELECT order_id, -100.00, 'UPI', 'SUCCESS'
FROM orders
WHERE order_date = '2026-01-10 10:00:00'
AND customer_id = (
    SELECT customer_id
    FROM customers
    WHERE email = 'fixture_asha@example.com'
);

-- TEST 2: Zero payment amount
INSERT INTO payments (order_id, amount, payment_method, payment_status)
SELECT order_id, 0.00, 'UPI', 'SUCCESS'
FROM orders
WHERE order_date = '2026-01-10 10:00:00'
AND customer_id = (
    SELECT customer_id
    FROM customers
    WHERE email = 'fixture_asha@example.com'
);

-- TEST 3: Invalid payment method
INSERT INTO payments (order_id, amount, payment_method, payment_status)
SELECT order_id, 100.00, 'BITCOIN', 'SUCCESS'
FROM orders
WHERE order_date = '2026-01-10 10:00:00'
AND customer_id = (
    SELECT customer_id
    FROM customers
    WHERE email = 'fixture_asha@example.com'
);

-- TEST 4: Invalid payment status
INSERT INTO payments (order_id, amount, payment_method, payment_status)
SELECT order_id, 100.00, 'UPI', 'INVALID_STATUS'
FROM orders
WHERE order_date = '2026-01-10 10:00:00'
AND customer_id = (
    SELECT customer_id
    FROM customers
    WHERE email = 'fixture_asha@example.com'
);

-- TEST 5: Invalid order foreign key
INSERT INTO payments (order_id, amount, payment_method, payment_status)
VALUES (2147483647, 100.00, 'UPI', 'SUCCESS');
