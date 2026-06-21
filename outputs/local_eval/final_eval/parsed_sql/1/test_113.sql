-- ===== Commit 113 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Large table with skewed data to force many heap page visits
DROP TABLE IF EXISTS skew_data CASCADE;
CREATE TABLE skew_data (id INT PRIMARY KEY, val INT, category TEXT);
INSERT INTO skew_data SELECT i, i % 10, 'cat' || (i % 5) FROM generate_series(1, 50000) i;
CREATE INDEX idx_skew_val ON skew_data (val);
ANALYZE skew_data;

-- Execution: Range query triggers get_actual_variable_endpoint with many heap page visits
SELECT count(*) FROM skew_data WHERE val BETWEEN 0 AND 4;
SELECT count(*) FROM skew_data WHERE category = 'cat0' AND val > 5;

-- Teardown
DROP TABLE IF EXISTS skew_data CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS skew_data CASCADE;
CREATE TABLE skew_data (id INT PRIMARY KEY, val INT, category TEXT);
INSERT INTO skew_data SELECT generate_series(1, 10000), (generate_series(1, 10000) % 200), 'cat' || (generate_series(1, 10000) % 200);
CREATE INDEX idx_skew_val ON skew_data(val);
ANALYZE skew_data;
DELETE FROM skew_data WHERE val >= 190;
ANALYZE skew_data;
SELECT * FROM skew_data WHERE val > 185;
SELECT * FROM skew_data WHERE val < 5;
DROP TABLE IF EXISTS skew_data CASCADE;

-- --- Test Case 3 ---
DROP TABLE IF EXISTS v21_113_endpoint CASCADE;
CREATE TABLE v21_113_endpoint (
  id integer PRIMARY KEY,
  filler name NOT NULL
) WITH (fillfactor = 10);
INSERT INTO v21_113_endpoint SELECT i, 'survivor' FROM generate_series(1, 10) AS g(i);
ANALYZE v21_113_endpoint;
BEGIN;
INSERT INTO v21_113_endpoint SELECT 100000 + i, md5(i::text)::name FROM generate_series(1, 1000) AS g(i);
ROLLBACK;
EXPLAIN SELECT * FROM v21_113_endpoint WHERE id > 100000;
DROP TABLE IF EXISTS v21_113_endpoint CASCADE;

