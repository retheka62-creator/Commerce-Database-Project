-- Migration V001
-- Create CUSTOMERS table

CREATE TABLE IF NOT EXISTS customers (

    customer_id INT AUTO_INCREMENT,

    customer_name VARCHAR(100) NOT NULL,

    email VARCHAR(150) NOT NULL,

    phone VARCHAR(20),

    PRIMARY KEY (customer_id),

    UNIQUE (email)

) ENGINE=InnoDB;