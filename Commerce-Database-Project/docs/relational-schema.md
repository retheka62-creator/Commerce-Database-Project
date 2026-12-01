# Commerce Database Project
## Relational Schema Design

### 1. Database Information

Database Name: commerce_db

Database Type: MySQL / MariaDB

Storage Engine: InnoDB

### 2. Tables

#### CUSTOMERS
- customer_id: INT, Primary Key, Auto Increment
- customer_name: VARCHAR(100), NOT NULL
- email: VARCHAR(150), UNIQUE, NOT NULL
- phone: VARCHAR(20)

#### PRODUCTS
- product_id: INT, Primary Key, Auto Increment
- product_name: VARCHAR(150), NOT NULL
- price: DECIMAL(10,2), CHECK (price > 0)
- stock: INT, CHECK (stock >= 0)

#### ORDERS
- order_id: INT, Primary Key, Auto Increment
- customer_id: INT, Foreign Key
- order_date: DATETIME, NOT NULL
- status: VARCHAR(20), NOT NULL

#### ORDER_ITEMS
- order_item_id: INT, Primary Key, Auto Increment
- order_id: INT, Foreign Key
- product_id: INT, Foreign Key
- quantity: INT, CHECK (quantity > 0)
- unit_price: DECIMAL(10,2), CHECK (unit_price > 0)

#### PAYMENTS
- payment_id: INT, Primary Key, Auto Increment
- order_id: INT, Foreign Key
- amount: DECIMAL(10,2), CHECK (amount > 0)
- payment_method: VARCHAR(20), NOT NULL
- payment_status: VARCHAR(20), NOT NULL

### 3. Relationships

1. One customer can place multiple orders.
2. One order can have multiple payments.
3. One order can contain multiple order items.
4. One product can appear in multiple order items.

### 4. Referential Integrity

All foreign keys will use InnoDB.

Parent records with dependent historical records cannot be deleted.

ON DELETE RESTRICT and ON UPDATE CASCADE will be used.

### 5. Data Retention

Customer, product, order, payment, and order-item history must be preserved.

Historical order prices will be retained using the unit_price column.

### 6. Database Integrity

The database will enforce:
- Primary Key constraints.
- Foreign Key constraints.
- UNIQUE constraints.
- NOT NULL constraints.
- CHECK constraints.
- Transaction-based payment validation.