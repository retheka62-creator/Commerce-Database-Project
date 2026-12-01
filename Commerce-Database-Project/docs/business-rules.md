# Commerce Database Project — Business Rules

## BR-01: Order Item Validation
An order must contain at least one order item before it can move into PROCESSING.

**Implementation:** Stored procedure `process_order()`.

**Test:** Attempt to process an empty order. The database must reject it.

## BR-02: Payment Validation
An order cannot be marked DELIVERED unless successful payments cover the complete order total.

**Implementation:** Payment validation using the `payments` and `order_items` tables, with a transaction.

**Test:** Attempt delivery of an unpaid or partially paid order. The database must reject it.

## BR-03: Inventory Validation
Product stock must never become negative when reserving inventory.

**Implementation:** Stored procedure `reserve_order_stock()` with transaction and stock validation.

**Test:** Attempt to reserve more products than available stock. The database must reject the operation.

## BR-04: Duplicate Stock Prevention
The same order must not deduct inventory more than once.

**Implementation:** `order_stock_reservations` table with a composite primary key on `(order_id, product_id)`.

**Test:** Attempt to reserve stock for the same order twice. The second attempt must be rejected.

## BR-05: Order Status Validation
An order must follow permitted status transitions.

**Implementation:** Stored procedure `update_order_status()`.

**Test:** Attempt an invalid transition, such as CONFIRMED directly to DELIVERED. The database must reject it.