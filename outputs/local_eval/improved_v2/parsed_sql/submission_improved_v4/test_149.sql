-- ===== Commit 149 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT, val TEXT);
INSERT INTO test_t1 VALUES (1, 'hello');

-- Execution: This triggers get_insert_query_def -> get_rule_list_toplevel
-- The whole-row var 'test_t1' in the VALUES clause needs special handling
INSERT INTO test_t1 SELECT * FROM (VALUES (test_t1)) AS subq(test_t1);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT, val TEXT);
INSERT INTO test_t2 VALUES (1, 'a'), (2, 'b');

-- Execution: This triggers get_rule_expr -> T_RowCompareExpr -> get_rule_list_toplevel
-- Comparing whole rows requires ROW() notation with type decoration
SELECT * FROM test_t2 WHERE (test_t2) = (SELECT test_t2 FROM test_t2 LIMIT 1);

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT, val TEXT, extra INT);
INSERT INTO test_t3 VALUES (1, 'a', NULL), (2, NULL, 5);

-- Execution: Row comparison with NULLs and mixed types
SELECT * FROM test_t3 WHERE (test_t3) IS NOT DISTINCT FROM (SELECT test_t3 FROM test_t3 LIMIT 1);

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT, val TEXT);
INSERT INTO test_t4 VALUES (1, 'test');

-- Execution: Nested subquery returning whole row
INSERT INTO test_t4 SELECT * FROM (SELECT (SELECT test_t4 FROM test_t4 LIMIT 1) AS test_t4) AS subq;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT, val TEXT);
INSERT INTO test_t5 VALUES (1, 'same'), (2, 'same');

-- Execution: Comparing rows with identical values
SELECT * FROM test_t5 WHERE (test_t5) = (SELECT test_t5 FROM test_t5 WHERE id = 1);

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

