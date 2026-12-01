-- Migration V003
-- Create ORDERS table

CREATE TABLE IF NOT EXISTS orders (

    order_id INT AUTO_INCREMENT,

    customer_id INT NOT NULL,

    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',

    PRIMARY KEY (order_id),

    CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,

    CONSTRAINT chk_order_status
    CHECK (
        status IN (
            'PENDING',
            'CONFIRMED',
            'PROCESSING',
            'SHIPPED',
            'DELIVERED',
            'CANCELLED'
        )
    )

) ENGINE=InnoDB;