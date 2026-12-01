-- Migration V005
-- Create PAYMENTS table

CREATE TABLE IF NOT EXISTS payments (

    payment_id INT AUTO_INCREMENT,

    order_id INT NOT NULL,

    amount DECIMAL(10,2) NOT NULL,

    payment_method VARCHAR(20) NOT NULL,

    payment_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',

    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (payment_id),

    CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,

    CONSTRAINT chk_payment_amount
    CHECK (amount > 0),

    CONSTRAINT chk_payment_method
    CHECK (
        payment_method IN (
            'UPI',
            'CARD',
            'NET_BANKING',
            'CASH'
        )
    ),

    CONSTRAINT chk_payment_status
    CHECK (
        payment_status IN (
            'PENDING',
            'SUCCESS',
            'FAILED',
            'REFUNDED'
        )
    )

) ENGINE=InnoDB;