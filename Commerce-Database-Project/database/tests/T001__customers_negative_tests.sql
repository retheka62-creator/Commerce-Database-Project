
-- T001: Customers Negative Tests
-- Commerce Database Project

-- TEST 1: Missing customer_name
INSERT INTO customers (email)
VALUES ('negative_missing_name@example.com');

-- TEST 2: Explicit NULL customer_name
INSERT INTO customers (customer_name, email)
VALUES (NULL, 'negative_null_name@example.com');

-- TEST 3: Duplicate email
INSERT INTO customers (customer_name, email)
VALUES ('Negative Duplicate', 'fixture_asha@example.com');

-- TEST 4: Duplicate email with another fixture email
INSERT INTO customers (customer_name, email)
VALUES ('Negative Duplicate 2', 'fixture_ravi@example.com');
