-- ===== Commit 137 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT, val TEXT);

-- Execution
-- Test basic VALUES clause transformation
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS t(id, val);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT, val TEXT);

-- Execution
-- Test VALUES with NULLs
SELECT * FROM (VALUES (NULL, 'a'), (2, NULL), (NULL, NULL)) AS t(id, val);

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT, val TEXT);

-- Execution
-- Test VALUES with single row
SELECT * FROM (VALUES (1, 'a')) AS t(id, val);

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT, val TEXT);

-- Execution
-- Test VALUES with many rows
SELECT * FROM (VALUES (1, 'a'), (2, 'b'), (3, 'c'), (4, 'd'), (5, 'e')) AS t(id, val);

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT, val TEXT);

-- Execution
-- Test VALUES in UNION
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS t(id, val)
UNION ALL
SELECT * FROM (VALUES (3, 'c'), (4, 'd')) AS t2(id, val);

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

