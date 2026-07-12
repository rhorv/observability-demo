-- Create a simple inventory table

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    sku VARCHAR(50) UNIQUE NOT NULL,
    price NUMERIC(10, 2) NOT NULL,
    stock INT NOT NULL
);

-- Seed it with basic dummy data to query
INSERT INTO products (name, sku, price, stock) VALUES
('Developer Coffee Mug', 'MUG-001', 14.99, 50),
('Mechanical Keyboard', 'KBD-042', 89.99, 15),
('Ergonomic Wrist Rest', 'WR-101', 24.50, 30);

