# Commerce Database Project

## 1. Project Overview

The Commerce Database Project focuses on converting business requirements into an enforceable relational database model.

The project implements database constraints, business rules, transactions, migrations, sample fixtures and negative SQL tests to maintain data integrity.

## 2. Technologies Used

- MySQL
- XAMPP Control Panel
- phpMyAdmin
- Visual Studio Code
- Git
- GitHub

## 3. Database Entities

The database contains five main entities:

1. CUSTOMERS
2. ORDERS
3. PAYMENTS
4. PRODUCTS
5. ORDER_ITEMS

## 4. Project Structure


Commerce-Database-Project/
├── database/
│   ├── fixtures/
│   │   └── sample_data.sql
│   ├── migrations/
│   │   ├── V001__create_customers.sql
│   │   ├── V002__create_products.sql
│   │   ├── V003__create_orders.sql
│   │   ├── V004__create_order_items.sql
│   │   ├── V005__create_payments.sql
│   │   └── V006__create_schema_migrations.sql
│   └── tests/
├── business_rules.sql
├── docs/
│   ├── business-rules.md
│   ├── relational-schema.md
│   └── rule-constraint-matrix.md
└── README.md

## 5. Business Rules

- BR-01: Orders must contain valid order items before processing.
- BR-02: Payment validation must be enforced before order delivery.
- BR-03: Product stock must never become negative.
- BR-04: Duplicate inventory deductions must be prevented.
- BR-05: Order status transitions must follow permitted workflows.

## 6. Database Implementation

The project uses:

- Primary keys and foreign keys.
- NOT NULL and CHECK constraints.
- Transaction management.
- Stored procedures.
- Inventory reservation tracking.
- Negative SQL tests.

## 7. How to Run the Project

1. Install XAMPP.
2. Start Apache and MySQL.
3. Open phpMyAdmin.
4. Create the database named `commerce_db`.
5. Execute the migration SQL files in version order.
6. Import the sample fixtures.
7. Execute the business rules SQL file.
8. Run the negative SQL tests individually.
9. Verify the database constraints and results.

**Note:** Run each migration only once unless it is designed to be safely repeatable. Follow the actual dependency order in the migration scripts.

## 8. Expected Outcomes

- Maintain referential integrity.
- Reject invalid database records.
- Prevent invalid inventory updates.
- Prevent duplicate stock reservations.
- Enforce permitted order status transitions.
- Provide reproducible database testing.

## 9. Project Deliverables

- ER Diagram
- Relational Database Schema
- Business Rules Documentation
- Rule-to-Constraint Matrix
- SQL Migration Scripts
- Sample Data Fixtures
- Negative SQL Tests

## 10. Author

Commerce Database Internship Project.