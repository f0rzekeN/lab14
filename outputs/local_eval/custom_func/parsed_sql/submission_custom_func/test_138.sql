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
# Line 170: relowner = matviewRel->rd_rel->relowner;
# Line 177: GetUserIdAndSecContext(&save_userid, &save_sec_context);
# Line 178: SetUserIdAndSecContext(relowner,
# Line 179: save_sec_context | SECURITY_RESTRICTED_OPERATION);
# Line 180: save_nestlevel = NewGUCNestLevel();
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

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS sales_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_sales_138 CASCADE;

CREATE TABLE sales_138 (
    sale_id SERIAL PRIMARY KEY,
    sale_date DATE,
    product_name VARCHAR(100),
    quantity INT,
    unit_price DECIMAL(10,2)
);

CREATE MATERIALIZED VIEW mv_sales_138 AS
SELECT * FROM sales_138;

-- Execution: Multiple REFRESH operations
-- Each REFRESH triggers Lines 170, 177-180
INSERT INTO sales_138 (sale_date, product_name, quantity, unit_price)
VALUES (CURRENT_DATE, 'Product A', 10, 25.00);
REFRESH MATERIALIZED VIEW mv_sales_138;

INSERT INTO sales_138 (sale_date, product_name, quantity, unit_price)
VALUES (CURRENT_DATE, 'Product B', 5, 50.00);
REFRESH MATERIALIZED VIEW mv_sales_138;

INSERT INTO sales_138 (sale_date, product_name, quantity, unit_price)
VALUES (CURRENT_DATE, 'Product C', 20, 15.00);
REFRESH MATERIALIZED VIEW mv_sales_138;

-- Verify
SELECT COUNT(*) FROM mv_sales_138;

-- Teardown
DROP TABLE IF EXISTS sales_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_sales_138 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS diverse_types_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_diverse_types_138 CASCADE;

CREATE TABLE diverse_types_138 (
    id INT PRIMARY KEY,
    bool_col BOOLEAN,
    int_col INT,
    bigint_col BIGINT,
    numeric_col NUMERIC(10,2),
    varchar_col VARCHAR(100),
    text_col TEXT,
    date_col DATE,
    timestamp_col TIMESTAMP,
    json_col JSON
);

CREATE MATERIALIZED VIEW mv_diverse_types_138 AS
SELECT * FROM diverse_types_138;

-- Insert various data types
INSERT INTO diverse_types_138 VALUES
  (1, TRUE, 100, 1000000, 99.99, 'test', 'text content', CURRENT_DATE, NOW(), '{"key": "value"}');

-- Execution: REFRESH with diverse types
REFRESH MATERIALIZED VIEW mv_diverse_types_138;

-- Verify
SELECT * FROM mv_diverse_types_138;

-- Teardown
DROP TABLE IF EXISTS diverse_types_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_diverse_types_138 CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS transactions_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_transaction_summary_138 CASCADE;

CREATE TABLE transactions_138 (
    transaction_id SERIAL PRIMARY KEY,
    account_id INT,
    transaction_type VARCHAR(20),
    amount DECIMAL(10,2),
    transaction_date DATE
);

INSERT INTO transactions_138 VALUES
  (1, 101, 'DEPOSIT', 1000.00, CURRENT_DATE),
  (2, 102, 'WITHDRAWAL', 500.00, CURRENT_DATE),
  (3, 101, 'WITHDRAWAL', 200.00, CURRENT_DATE);

CREATE MATERIALIZED VIEW mv_transaction_summary_138 AS
SELECT
    account_id,
    transaction_type,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount,
    AVG(amount) AS avg_amount
FROM transactions_138
GROUP BY account_id, transaction_type;

-- Add new transaction
INSERT INTO transactions_138 VALUES (4, 103, 'DEPOSIT', 1500.00, CURRENT_DATE);

-- Execution: REFRESH aggregated view
REFRESH MATERIALIZED VIEW mv_transaction_summary_138;

-- Verify
SELECT * FROM mv_transaction_summary_138 ORDER BY account_id, transaction_type;

-- Teardown
DROP TABLE IF EXISTS transactions_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_transaction_summary_138 CASCADE;

-- --- Test Case 7 ---
-- Setup
DROP TABLE IF EXISTS employees_138 CASCADE;
DROP TABLE IF EXISTS departments_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_employee_details_138 CASCADE;

CREATE TABLE departments_138 (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(50),
    budget DECIMAL(12,2)
);

CREATE TABLE employees_138 (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    dept_id INT REFERENCES departments_138(dept_id),
    salary DECIMAL(10,2),
    hire_date DATE
);

INSERT INTO departments_138 VALUES
  (1, 'Engineering', 500000.00), (2, 'Sales', 300000.00);

INSERT INTO employees_138 VALUES
  (1, 'John Doe', 1, 75000.00, '2020-01-15'),
  (2, 'Jane Smith', 1, 80000.00, '2019-03-20'),
  (3, 'Bob Johnson', 2, 60000.00, '2021-07-01');

CREATE MATERIALIZED VIEW mv_employee_details_138 AS
SELECT
    e.emp_id,
    e.emp_name,
    e.salary,
    d.dept_name,
    d.budget,
    (SELECT COUNT(*) FROM employees_138 WHERE dept_id = e.dept_id) AS dept_count
FROM employees_138 e
JOIN departments_138 d ON e.dept_id = d.dept_id;

-- Add new employee
INSERT INTO employees_138 VALUES (4, 'Alice Brown', 1, 70000.00, '2022-02-15');

-- Execution: REFRESH with JOIN and subquery
REFRESH MATERIALIZED VIEW mv_employee_details_138;

-- Verify
SELECT * FROM mv_employee_details_138 ORDER BY emp_id;

-- Teardown
DROP TABLE IF EXISTS employees_138 CASCADE;
DROP TABLE IF EXISTS departments_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_employee_details_138 CASCADE;

