-- ===== Commit 118 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);

-- Execution: Try to create a non-ON-SELECT rule named "_RETURN" on a regular table
CREATE RULE "_RETURN" AS ON INSERT TO test_t1 DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
CREATE VIEW test_v2 AS SELECT * FROM test_t2;

-- Execution: Try to create a non-ON-SELECT rule named "_RETURN" on the view
CREATE RULE "_RETURN" AS ON INSERT TO test_v2 DO INSTEAD NOTHING;

-- Teardown
DROP VIEW IF EXISTS test_v2 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);

-- Execution: Create an ON SELECT rule named "_RETURN" on a regular table (should succeed)
CREATE RULE "_RETURN" AS ON SELECT TO test_t3 DO INSTEAD SELECT * FROM test_t3;

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

