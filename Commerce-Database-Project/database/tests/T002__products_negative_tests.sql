
-- T002: Products Negative Tests
-- Commerce Database Project

-- TEST 1: Negative price
INSERT INTO products (product_name, price, stock)
VALUES ('Negative Price Product', -100.00, 10);

-- TEST 2: Zero price
INSERT INTO products (product_name, price, stock)
VALUES ('Zero Price Product', 0.00, 10);

-- TEST 3: Negative stock
INSERT INTO products (product_name, price, stock)
VALUES ('Negative Stock Product', 100.00, -5);
