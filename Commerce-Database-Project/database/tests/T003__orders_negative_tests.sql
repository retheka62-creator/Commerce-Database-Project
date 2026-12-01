-- TEST 1: Invalid customer foreign key
INSERT INTO orders (customer_id, status)
VALUES (2147483647, 'PENDING');

-- TEST 2: Invalid order status
INSERT INTO orders (customer_id, status)
SELECT customer_id, 'INVALID_STATUS'
FROM customers
WHERE email = 'fixture_asha@example.com';
