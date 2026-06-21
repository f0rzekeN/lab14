-- ===== Commit 149 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (a int, b int);
INSERT INTO test_t1 VALUES (1, 2);

-- Execution: Create a view that uses INSERT with single-row VALUES and a whole-row Var
DROP VIEW IF EXISTS test_v CASCADE;
CREATE VIEW test_v1 AS
INSERT INTO test_t1 VALUES ((SELECT test_t1 FROM test_t1 LIMIT 1));
SELECT pg_get_viewdef('test_v1');

-- Teardown
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (x int, y int);
INSERT INTO test_t2 VALUES (1, 2), (3, 4);

-- Execution: Create a view with a row comparison involving whole-row Vars
DROP VIEW IF EXISTS test_v CASCADE;
CREATE VIEW test_v2 AS
SELECT * FROM test_t2 WHERE (test_t2, test_t2) > (ROW(1,2), ROW(3,4));
SELECT pg_get_viewdef('test_v2');

-- Teardown
DROP VIEW IF EXISTS test_v2 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

