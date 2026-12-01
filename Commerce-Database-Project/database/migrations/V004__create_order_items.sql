-- Migration V004
-- Create ORDER_ITEMS table

CREATE TABLE IF NOT EXISTS order_items (

    order_item_id INT AUTO_INCREMENT,

    order_id INT NOT NULL,

    product_id INT NOT NULL,

    quantity INT NOT NULL,

    unit_price DECIMAL(10,2) NOT NULL,

    PRIMARY KEY (order_item_id),

    CONSTRAINT fk_order_items_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,

    CONSTRAINT fk_order_items_product
    FOREIGN KEY (product_id)
    REFERENCES products(product_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,

    CONSTRAINT chk_order_item_quantity
    CHECK (quantity > 0),

    CONSTRAINT chk_order_item_price
    CHECK (unit_price > 0),

    CONSTRAINT uq_order_product
    UNIQUE (order_id, product_id)

) ENGINE=InnoDB;