INSERT INTO customers (customer_name, email, phone)
VALUES
('Fixture Asha', 'fixture_asha@example.com', '9000000001'),
('Fixture Ravi', 'fixture_ravi@example.com', '9000000002'),
('Fixture Meena', 'fixture_meena@example.com', '9000000003')
ON DUPLICATE KEY UPDATE email = VALUES(email);

INSERT INTO products (product_name, price, stock)
SELECT 'Fixture Laptop', 45000.00, 10
WHERE NOT EXISTS (
    SELECT 1 FROM products
    WHERE product_name = 'Fixture Laptop'
);

INSERT INTO products (product_name, price, stock)
SELECT 'Fixture Mouse', 500.00, 50
WHERE NOT EXISTS (
    SELECT 1 FROM products
    WHERE product_name = 'Fixture Mouse'
);

INSERT INTO products (product_name, price, stock)
SELECT 'Fixture Keyboard', 1200.00, 25
WHERE NOT EXISTS (
    SELECT 1 FROM products
    WHERE product_name = 'Fixture Keyboard'
);

INSERT INTO products (product_name, price, stock)
SELECT 'Fixture Monitor', 15000.00, 15
WHERE NOT EXISTS (
    SELECT 1 FROM products
    WHERE product_name = 'Fixture Monitor'
);

INSERT INTO products (product_name, price, stock)
SELECT 'Fixture Webcam', 2500.00, 20
WHERE NOT EXISTS (
    SELECT 1 FROM products
    WHERE product_name = 'Fixture Webcam'
);

-- Order 1: Asha
INSERT INTO orders (customer_id, order_date, status)
SELECT c.customer_id, '2026-01-10 10:00:00', 'CONFIRMED'
FROM customers c
WHERE c.email = 'fixture_asha@example.com'
AND NOT EXISTS (
    SELECT 1 FROM orders o
    WHERE o.customer_id = c.customer_id
    AND o.order_date = '2026-01-10 10:00:00'
);

-- Order 2: Ravi
INSERT INTO orders (customer_id, order_date, status)
SELECT c.customer_id, '2026-01-11 10:00:00', 'CONFIRMED'
FROM customers c
WHERE c.email = 'fixture_ravi@example.com'
AND NOT EXISTS (
    SELECT 1 FROM orders o
    WHERE o.customer_id = c.customer_id
    AND o.order_date = '2026-01-11 10:00:00'
);

-- Order 3: Meena
INSERT INTO orders (customer_id, order_date, status)
SELECT c.customer_id, '2026-01-12 10:00:00', 'PENDING'
FROM customers c
WHERE c.email = 'fixture_meena@example.com'
AND NOT EXISTS (
    SELECT 1 FROM orders o
    WHERE o.customer_id = c.customer_id
    AND o.order_date = '2026-01-12 10:00:00'
);

-- Order 4: Asha (second order)
INSERT INTO orders (customer_id, order_date, status)
SELECT c.customer_id, '2026-01-13 10:00:00', 'CONFIRMED'
FROM customers c
WHERE c.email = 'fixture_asha@example.com'
AND NOT EXISTS (
    SELECT 1 FROM orders o
    WHERE o.customer_id = c.customer_id
    AND o.order_date = '2026-01-13 10:00:00'
);

-- Order 1: Asha - Laptop
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, 45000.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Laptop'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-10 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM order_items oi
    WHERE oi.order_id = o.order_id
    AND oi.product_id = p.product_id
);

-- Order 1: Asha - Mouse
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 2, 500.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Mouse'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-10 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM order_items oi
    WHERE oi.order_id = o.order_id
    AND oi.product_id = p.product_id
);

-- Order 2: Ravi - Keyboard
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, 1200.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Keyboard'
WHERE c.email = 'fixture_ravi@example.com'
AND o.order_date = '2026-01-11 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM order_items oi
    WHERE oi.order_id = o.order_id
    AND oi.product_id = p.product_id
);

-- Order 3: Meena - Monitor
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, 15000.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Monitor'
WHERE c.email = 'fixture_meena@example.com'
AND o.order_date = '2026-01-12 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM order_items oi
    WHERE oi.order_id = o.order_id
    AND oi.product_id = p.product_id
);

-- Order 4: Asha - Webcam
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, 2500.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Webcam'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-13 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM order_items oi
    WHERE oi.order_id = o.order_id
    AND oi.product_id = p.product_id
);

-- Order 4: Asha - Mouse
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, 500.00
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON p.product_name = 'Fixture Mouse'
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-13 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM order_items oi
    WHERE oi.order_id = o.order_id
    AND oi.product_id = p.product_id
);

-- Payment 1: Asha Order 1
INSERT INTO payments
(order_id, amount, payment_method, payment_status)
SELECT o.order_id, 46000.00, 'UPI', 'SUCCESS'
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-10 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM payments p
    WHERE p.order_id = o.order_id
    AND p.amount = 46000.00
    AND p.payment_method = 'UPI'
);

-- Payment 2: Ravi Order 2
INSERT INTO payments
(order_id, amount, payment_method, payment_status)
SELECT o.order_id, 1200.00, 'CARD', 'SUCCESS'
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE c.email = 'fixture_ravi@example.com'
AND o.order_date = '2026-01-11 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM payments p
    WHERE p.order_id = o.order_id
    AND p.amount = 1200.00
    AND p.payment_method = 'CARD'
);

-- Payment 3: Meena Order 3
INSERT INTO payments
(order_id, amount, payment_method, payment_status)
SELECT o.order_id, 5000.00, 'UPI', 'PENDING'
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE c.email = 'fixture_meena@example.com'
AND o.order_date = '2026-01-12 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM payments p
    WHERE p.order_id = o.order_id
    AND p.amount = 5000.00
    AND p.payment_method = 'UPI'
);

-- Payment 4: Asha Order 4
INSERT INTO payments
(order_id, amount, payment_method, payment_status)
SELECT o.order_id, 3000.00, 'NET_BANKING', 'SUCCESS'
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE c.email = 'fixture_asha@example.com'
AND o.order_date = '2026-01-13 10:00:00'
AND NOT EXISTS (
    SELECT 1 FROM payments p
    WHERE p.order_id = o.order_id
    AND p.amount = 3000.00
    AND p.payment_method = 'NET_BANKING'
);