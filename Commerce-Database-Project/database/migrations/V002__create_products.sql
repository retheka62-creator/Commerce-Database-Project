-- Migration V002
-- Create PRODUCTS table

CREATE TABLE IF NOT EXISTS products (

    product_id INT AUTO_INCREMENT,

    product_name VARCHAR(150) NOT NULL,

    price DECIMAL(10,2) NOT NULL,

    stock INT NOT NULL DEFAULT 0,

    PRIMARY KEY (product_id),

    CONSTRAINT chk_product_price
    CHECK (price > 0),

    CONSTRAINT chk_product_stock
    CHECK (stock >= 0)

) ENGINE=InnoDB;