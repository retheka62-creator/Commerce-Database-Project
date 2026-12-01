# Commerce Database Project

Business Rule-to-Constraint Matrix

| Rule ID | Business Rule | Affected Tables | Database Enforcement |
| :--- | :--- | :--- | :--- |
| BR-01 | Every order must belong to an existing customer. | ORDERS, CUSTOMERS | Foreign Key |
| BR-02 | Product price must be positive and stock cannot be negative. | PRODUCTS | CHECK Constraints |
| BR-03 | Every order item must reference an existing order and product. Quantity and unit price must be positive. | ORDER_ITEMS, ORDERS, PRODUCTS | Foreign Keys and CHECK Constraints |
| BR-04 | Every payment must reference an existing order and have a positive amount and valid payment details. | PAYMENTS, ORDERS | Foreign Key and CHECK Constraints |
| BR-05 | An order cannot be marked as DELIVERED unless its full required payment has been successfully collected. | ORDERS, ORDER_ITEMS, PAYMENTS | Transaction Boundary and Validation Logic |

## Additional Integrity Requirements

1. Primary keys must uniquely identify every record.
2. Customer email addresses must be unique.
3. Order status must contain only permitted values.
4. Payment status must contain only permitted values.
5. Product stock must never become negative.
6. Referential integrity must prevent orphan records.

## Conclusion

The database will enforce business rules through primary keys, foreign keys, CHECK constraints, UNIQUE constraints, and transaction-based validation.
