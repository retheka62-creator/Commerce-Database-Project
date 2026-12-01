-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 01, 2026 at 01:13 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `commerce_db`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `deliver_order` (IN `p_order_id` INT)   BEGIN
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

END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `process_order` (IN `p_order_id` INT)   BEGIN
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
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `reserve_order_stock` (IN `p_order_id` INT)   BEGIN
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

END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `update_order_status` (IN `p_order_id` INT, IN `p_new_status` VARCHAR(30))   BEGIN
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

END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `customers`
--

CREATE TABLE `customers` (
  `customer_id` int(11) NOT NULL,
  `customer_name` varchar(100) NOT NULL,
  `email` varchar(150) NOT NULL,
  `phone` varchar(20) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `customers`
--

INSERT INTO `customers` (`customer_id`, `customer_name`, `email`, `phone`) VALUES
(1, 'Riya', 'riya@gmail.com', '9876543210'),
(7, 'Fixture Asha', 'fixture_asha@example.com', '9000000001'),
(8, 'Fixture Ravi', 'fixture_ravi@example.com', '9000000002'),
(9, 'Fixture Meena', 'fixture_meena@example.com', '9000000003');

-- --------------------------------------------------------

--
-- Table structure for table `orders`
--

CREATE TABLE `orders` (
  `order_id` int(11) NOT NULL,
  `customer_id` int(11) NOT NULL,
  `order_date` datetime NOT NULL DEFAULT current_timestamp(),
  `status` varchar(20) NOT NULL DEFAULT 'PENDING'
) ;

--
-- Dumping data for table `orders`
--

INSERT INTO `orders` (`order_id`, `customer_id`, `order_date`, `status`) VALUES
(1, 1, '2026-12-01 14:36:53', 'CONFIRMED'),
(3, 7, '2026-01-10 10:00:00', 'CONFIRMED'),
(4, 8, '2026-01-11 10:00:00', 'PROCESSING'),
(5, 9, '2026-01-12 10:00:00', 'PROCESSING'),
(6, 7, '2026-01-13 10:00:00', 'CONFIRMED');

-- --------------------------------------------------------

--
-- Table structure for table `order_items`
--

CREATE TABLE `order_items` (
  `order_item_id` int(11) NOT NULL,
  `order_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `quantity` int(11) NOT NULL,
  `unit_price` decimal(10,2) NOT NULL
) ;

--
-- Dumping data for table `order_items`
--

INSERT INTO `order_items` (`order_item_id`, `order_id`, `product_id`, `quantity`, `unit_price`) VALUES
(1, 1, 1, 2, 45000.00),
(3, 3, 3, 1, 45000.00),
(4, 3, 4, 2, 500.00),
(5, 4, 5, 1, 1200.00),
(6, 5, 6, 1, 15000.00),
(7, 6, 7, 1, 2500.00),
(8, 6, 4, 1, 500.00);

-- --------------------------------------------------------

--
-- Table structure for table `order_stock_reservations`
--

CREATE TABLE `order_stock_reservations` (
  `order_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `quantity_reserved` int(11) NOT NULL,
  `reserved_at` timestamp NOT NULL DEFAULT current_timestamp()
) ;

--
-- Dumping data for table `order_stock_reservations`
--

INSERT INTO `order_stock_reservations` (`order_id`, `product_id`, `quantity_reserved`, `reserved_at`) VALUES
(4, 5, 1, '2026-12-01 11:39:18');

-- --------------------------------------------------------

--
-- Table structure for table `payments`
--

CREATE TABLE `payments` (
  `payment_id` int(11) NOT NULL,
  `order_id` int(11) NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `payment_method` varchar(20) NOT NULL,
  `payment_status` varchar(20) NOT NULL DEFAULT 'PENDING',
  `payment_date` datetime NOT NULL DEFAULT current_timestamp()
) ;

--
-- Dumping data for table `payments`
--

INSERT INTO `payments` (`payment_id`, `order_id`, `amount`, `payment_method`, `payment_status`, `payment_date`) VALUES
(1, 1, 45000.00, 'UPI', 'SUCCESS', '2026-12-01 14:43:01'),
(3, 3, 46000.00, 'UPI', 'SUCCESS', '2026-12-01 15:15:14'),
(4, 4, 1200.00, 'CARD', 'SUCCESS', '2026-12-01 15:15:15'),
(5, 5, 5000.00, 'UPI', 'PENDING', '2026-12-01 15:15:15'),
(6, 6, 3000.00, 'NET_BANKING', 'SUCCESS', '2026-12-01 15:15:15');

-- --------------------------------------------------------

--
-- Table structure for table `products`
--

CREATE TABLE `products` (
  `product_id` int(11) NOT NULL,
  `product_name` varchar(150) NOT NULL,
  `price` decimal(10,2) NOT NULL,
  `stock` int(11) NOT NULL DEFAULT 0
) ;

--
-- Dumping data for table `products`
--

INSERT INTO `products` (`product_id`, `product_name`, `price`, `stock`) VALUES
(1, 'Laptop', 45000.00, 10),
(2, 'Webcam', 2500.00, 0),
(3, 'Fixture Laptop', 45000.00, 10),
(4, 'Fixture Mouse', 500.00, 50),
(5, 'Fixture Keyboard', 1200.00, 23),
(6, 'Fixture Monitor', 15000.00, 15),
(7, 'Fixture Webcam', 2500.00, 20);

-- --------------------------------------------------------

--
-- Table structure for table `schema_migrations`
--

CREATE TABLE `schema_migrations` (
  `version` varchar(20) NOT NULL,
  `description` varchar(255) NOT NULL,
  `executed_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `schema_migrations`
--

INSERT INTO `schema_migrations` (`version`, `description`, `executed_at`) VALUES
('V001', 'Create customers table', '2026-12-01 14:58:16'),
('V002', 'Create products table', '2026-12-01 14:58:16'),
('V003', 'Create orders table', '2026-12-01 14:58:16'),
('V004', 'Create order_items table', '2026-12-01 14:58:16'),
('V005', 'Create payments table', '2026-12-01 14:58:16'),
('V006', 'Create schema_migrations table', '2026-12-01 14:58:16');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `customers`
--
ALTER TABLE `customers`
  ADD PRIMARY KEY (`customer_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Indexes for table `orders`
--
ALTER TABLE `orders`
  ADD PRIMARY KEY (`order_id`),
  ADD KEY `fk_orders_customer` (`customer_id`);

--
-- Indexes for table `order_items`
--
ALTER TABLE `order_items`
  ADD PRIMARY KEY (`order_item_id`),
  ADD UNIQUE KEY `uq_order_product` (`order_id`,`product_id`),
  ADD KEY `fk_order_items_product` (`product_id`);

--
-- Indexes for table `order_stock_reservations`
--
ALTER TABLE `order_stock_reservations`
  ADD PRIMARY KEY (`order_id`,`product_id`),
  ADD KEY `product_id` (`product_id`);

--
-- Indexes for table `payments`
--
ALTER TABLE `payments`
  ADD PRIMARY KEY (`payment_id`),
  ADD KEY `fk_payments_order` (`order_id`);

--
-- Indexes for table `products`
--
ALTER TABLE `products`
  ADD PRIMARY KEY (`product_id`);

--
-- Indexes for table `schema_migrations`
--
ALTER TABLE `schema_migrations`
  ADD PRIMARY KEY (`version`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `customers`
--
ALTER TABLE `customers`
  MODIFY `customer_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=23;

--
-- AUTO_INCREMENT for table `orders`
--
ALTER TABLE `orders`
  MODIFY `order_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `order_items`
--
ALTER TABLE `order_items`
  MODIFY `order_item_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `payments`
--
ALTER TABLE `payments`
  MODIFY `payment_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `products`
--
ALTER TABLE `products`
  MODIFY `product_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `orders`
--
ALTER TABLE `orders`
  ADD CONSTRAINT `fk_orders_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`) ON UPDATE CASCADE;

--
-- Constraints for table `order_items`
--
ALTER TABLE `order_items`
  ADD CONSTRAINT `fk_order_items_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_order_items_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`) ON UPDATE CASCADE;

--
-- Constraints for table `order_stock_reservations`
--
ALTER TABLE `order_stock_reservations`
  ADD CONSTRAINT `order_stock_reservations_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`),
  ADD CONSTRAINT `order_stock_reservations_ibfk_2` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`);

--
-- Constraints for table `payments`
--
ALTER TABLE `payments`
  ADD CONSTRAINT `fk_payments_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`) ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
