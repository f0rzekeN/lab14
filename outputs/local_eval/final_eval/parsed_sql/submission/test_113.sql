-- ===== Commit 113 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_tame CASCADE;
CREATE TABLE test_tame (val INT, filler TEXT);

-- Force the filler column to use PLAIN storage to bypass TOAST compression
ALTER TABLE test_tame ALTER COLUMN filler SET STORAGE PLAIN;
CREATE INDEX idx_tame ON test_tame(val);

-- Insert 250 rows (each ~3000 bytes). This ensures rows are distributed across more than 100 pages
INSERT INTO test_tame SELECT g, repeat('x', 3000) FROM generate_series(1, 250) g;

-- Gather statistics so that the planner knows the upper limit in pg_statistic
ANALYZE test_tame;

-- Delete the upper range of rows, leaving many pages with only dead/invisible tuples
DELETE FROM test_tame WHERE val > 10;

-- Execution
-- Execute EXPLAIN to trigger get_actual_variable_range backwards scanning
-- It will encounter over 100 dead heap pages and trigger the VISITED_PAGES_LIMIT protection break
EXPLAIN SELECT * FROM test_tame WHERE val > 300;

-- Teardown
DROP TABLE IF EXISTS test_tame CASCADE;

