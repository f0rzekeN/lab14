-- ===== Commit 138 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS base_table_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_138 CASCADE;

CREATE TABLE base_table_138 (
    id INT PRIMARY KEY,
    name VARCHAR(50),
    value INT
);

INSERT INTO base_table_138 VALUES
  (1, 'Alice', 100), (2, 'Bob', 200), (3, 'Charlie', 300);

-- Create materialized view
CREATE MATERIALIZED VIEW mv_138 AS
SELECT * FROM base_table_138;

-- Execution: REFRESH MATERIALIZED VIEW
-- This triggers Lines 170, 177-180:
-- Line 170: relowner = matviewRel->rd_rel->relowner;
-- Line 177: GetUserIdAndSecContext(&save_userid, &save_sec_context);
-- Line 178: SetUserIdAndSecContext(relowner,
-- Line 179: save_sec_context | SECURITY_RESTRICTED_OPERATION);
-- Line 180: save_nestlevel = NewGUCNestLevel();
REFRESH MATERIALIZED VIEW mv_138;

-- Verify
SELECT * FROM mv_138 ORDER BY id;

-- Teardown
DROP TABLE IF EXISTS base_table_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_138 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS products_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_products_138 CASCADE;

CREATE TABLE products_138 (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    price DECIMAL(10,2),
    category VARCHAR(50)
);

-- Add unique index for CONCURRENTLY refresh
CREATE UNIQUE INDEX idx_products_138_id ON products_138(product_id);

INSERT INTO products_138 (product_name, price, category)
VALUES
  ('Laptop', 999.99, 'Electronics'),
  ('Mouse', 29.99, 'Electronics'),
  ('Desk', 299.99, 'Furniture');

CREATE MATERIALIZED VIEW mv_products_138 AS
SELECT * FROM products_138;

-- Update base table
INSERT INTO products_138 (product_name, price, category)
VALUES
  ('Chair', 199.99, 'Furniture'),
  ('Monitor', 399.99, 'Electronics');

-- Execution: REFRESH CONCURRENTLY
-- This tests the same code path with CONCURRENTLY option
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_products_138;

-- Verify
SELECT * FROM mv_products_138 ORDER BY product_id;

-- Teardown
DROP TABLE IF EXISTS products_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_products_138 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS orders_138 CASCADE;
DROP TABLE IF EXISTS customers_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_order_summary_138 CASCADE;

CREATE TABLE customers_138 (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    region VARCHAR(50)
);

CREATE TABLE orders_138 (
    order_id INT PRIMARY KEY,
    customer_id INT REFERENCES customers_138(customer_id),
    order_date DATE,
    amount DECIMAL(10,2)
);

INSERT INTO customers_138 VALUES
  (1, 'Customer A', 'North'), (2, 'Customer B', 'South');

INSERT INTO orders_138 VALUES
  (1, 1, CURRENT_DATE, 100.00), (2, 1, CURRENT_DATE, 200.00), (3, 2, CURRENT_DATE, 150.00);

CREATE MATERIALIZED VIEW mv_order_summary_138 AS
SELECT
    c.customer_name,
    c.region,
    COUNT(o.order_id) AS order_count,
    SUM(o.amount) AS total_amount
FROM customers_138 c
LEFT JOIN orders_138 o ON c.customer_id = o.customer_id
GROUP BY c.customer_name, c.region;

-- Add more orders
INSERT INTO orders_138 VALUES (4, 1, CURRENT_DATE, 300.00);

-- Execution: REFRESH complex view
REFRESH MATERIALIZED VIEW mv_order_summary_138;

-- Verify
SELECT * FROM mv_order_summary_138 ORDER BY customer_name;

-- Teardown
DROP TABLE IF EXISTS orders_138 CASCADE;
DROP TABLE IF EXISTS customers_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_order_summary_138 CASCADE;

