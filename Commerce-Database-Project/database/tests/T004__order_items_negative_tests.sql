-- TEST 1: Zero quantity
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 0, 500.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Mouse'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-10 10:00:00';

-- TEST 2: Negative quantity
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, -2, 500.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Mouse'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-10 10:00:00';

-- TEST 3: Negative unit price
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, -500.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Webcam'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-13 10:00:00';

-- TEST 4: Invalid order foreign key
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT 2147483647, product_id, 1, 500.00
FROM products
WHERE product_name = 'Fixture Mouse';

-- TEST 5: Invalid product foreign key
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT order_id, 2147483647, 1, 500.00
FROM orders
WHERE order_date = '2026-01-10 10:00:00'
AND customer_id = (
    SELECT customer_id
    FROM customers
    WHERE email = 'fixture_asha@example.com'
);
