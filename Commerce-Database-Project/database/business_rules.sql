-- =========================================================
-- SECTION 1: DATABASE INSPECTION
-- =========================================================

SELECT VERSION() AS database_version;

SHOW CREATE TABLE orders;

SHOW CREATE TABLE products;

SHOW CREATE TABLE order_items;

SHOW CREATE TABLE payments;

-- =========================================================
-- SECTION 2: BR-01
-- ORDER ITEMS VALIDATION
-- =========================================================

DELIMITER //

CREATE PROCEDURE process_order(
    IN p_order_id INT
)
BEGIN
    DECLARE v_item_count INT DEFAULT 0;
    DECLARE v_status VARCHAR(30);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT status
    INTO v_status
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    IF v_status <> 'CONFIRMED' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only confirmed orders can be processed';
    END IF;

    SELECT COUNT(*)
    INTO v_item_count
    FROM order_items
    WHERE order_id = p_order_id;

    IF v_item_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order must contain at least one item';
    END IF;

    UPDATE orders
    SET status = 'PROCESSING'
    WHERE order_id = p_order_id;

    COMMIT;
END //

DELIMITER ;


-- =========================================================
-- SECTION 3: BR-02
-- PAYMENT VALIDATION BEFORE DELIVERY
-- =========================================================
DROP PROCEDURE IF EXISTS deliver_order;

DELIMITER //

CREATE PROCEDURE deliver_order(
    IN p_order_id INT
)
BEGIN
    DECLARE v_status VARCHAR(30);
    DECLARE v_order_total DECIMAL(12,2) DEFAULT 0;
    DECLARE v_payment_total DECIMAL(12,2) DEFAULT 0;
    DECLARE v_found BOOLEAN DEFAULT TRUE;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_found = FALSE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Lock the order record
    SELECT status
    INTO v_status
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    IF NOT v_found THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    -- Calculate order total
    SELECT COALESCE(SUM(quantity * unit_price), 0)
    INTO v_order_total
    FROM order_items
    WHERE order_id = p_order_id;

    -- Calculate successful payments only
    SELECT COALESCE(SUM(amount), 0)
    INTO v_payment_total
    FROM payments
    WHERE order_id = p_order_id
    AND payment_status = 'SUCCESS';

    -- An order must contain items
    IF v_order_total <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order has no valid items';
    END IF;

    -- Verify full payment
    IF v_payment_total < v_order_total THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Payment is insufficient for delivery';
    END IF;

    -- Delivery requires SHIPPED status
    IF v_status <> 'SHIPPED' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only shipped orders can be delivered';
    END IF;

    -- Update order status
    UPDATE orders
    SET status = 'DELIVERED'
    WHERE order_id = p_order_id;

    COMMIT;

END //

DELIMITER ;


-- =========================================================
-- SECTION 4: BR-03
-- SAFE INVENTORY MANAGEMENT
-- =========================================================

-- =====================================================
-- BR-04: DUPLICATE RESERVATION PROTECTION
-- =====================================================

DROP PROCEDURE IF EXISTS reserve_order_stock;

DELIMITER //

CREATE PROCEDURE reserve_order_stock(
    IN p_order_id INT
)
BEGIN
    DECLARE v_status VARCHAR(30);
    DECLARE v_order_exists INT DEFAULT 0;
    DECLARE v_item_count INT DEFAULT 0;
    DECLARE v_product_count INT DEFAULT 0;
    DECLARE v_updated_count INT DEFAULT 0;
    DECLARE v_reserved_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Lock order to prevent concurrent duplicate processing
    SELECT COUNT(*)
    INTO v_order_exists
    FROM orders
    WHERE order_id = p_order_id;

    IF v_order_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    SELECT status
    INTO v_status
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    IF v_status <> 'PROCESSING' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order must be PROCESSING';
    END IF;

    -- Check whether stock was already reserved
    SELECT COUNT(*)
    INTO v_reserved_count
    FROM order_stock_reservations
    WHERE order_id = p_order_id;

    IF v_reserved_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Stock already reserved for this order';
    END IF;

    -- Check order items
    SELECT COUNT(*)
    INTO v_item_count
    FROM order_items
    WHERE order_id = p_order_id;

    IF v_item_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order contains no items';
    END IF;

    SELECT COUNT(DISTINCT product_id)
    INTO v_product_count
    FROM order_items
    WHERE order_id = p_order_id;

    -- Deduct stock only when sufficient
    UPDATE products p
    JOIN (
        SELECT product_id, SUM(quantity) AS required_qty
        FROM order_items
        WHERE order_id = p_order_id
        GROUP BY product_id
    ) oi ON p.product_id = oi.product_id
    SET p.stock = p.stock - oi.required_qty
    WHERE p.stock >= oi.required_qty;

    SET v_updated_count = ROW_COUNT();

    IF v_updated_count <> v_product_count THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient stock';
    END IF;

    -- Record successful reservations
    INSERT INTO order_stock_reservations
    (order_id, product_id, quantity_reserved)

    SELECT
        p_order_id,
        product_id,
        SUM(quantity)
    FROM order_items
    WHERE order_id = p_order_id
    GROUP BY product_id;

    COMMIT;

END //

DELIMITER ;


-- =========================================================
-- SECTION 6: BR-05
-- VALID ORDER STATUS TRANSITIONS
-- =========================================================

-- =====================================================
-- BR-05: VALID ORDER STATUS TRANSITIONS
-- =====================================================

DROP PROCEDURE IF EXISTS update_order_status;

DELIMITER //

CREATE PROCEDURE update_order_status(
    IN p_order_id INT,
    IN p_new_status VARCHAR(30)
)
BEGIN
    DECLARE v_current_status VARCHAR(30);
    DECLARE v_order_exists INT DEFAULT 0;
    DECLARE v_valid_transition INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Check order existence
    SELECT COUNT(*)
    INTO v_order_exists
    FROM orders
    WHERE order_id = p_order_id;

    IF v_order_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    -- Lock the order record
    SELECT status
    INTO v_current_status
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    -- Validate permitted transitions
    IF (v_current_status = 'PENDING'
        AND p_new_status IN ('CONFIRMED', 'CANCELLED'))

       OR (v_current_status = 'CONFIRMED'
        AND p_new_status IN ('PROCESSING', 'CANCELLED'))

       OR (v_current_status = 'PROCESSING'
        AND p_new_status IN ('SHIPPED', 'CANCELLED'))

       OR (v_current_status = 'SHIPPED'
        AND p_new_status = 'DELIVERED')

    THEN
        SET v_valid_transition = 1;
    END IF;

    IF v_valid_transition = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid order status transition';
    END IF;

    -- Update status
    UPDATE orders
    SET status = p_new_status
    WHERE order_id = p_order_id;

    COMMIT;

END //

DELIMITER ;


