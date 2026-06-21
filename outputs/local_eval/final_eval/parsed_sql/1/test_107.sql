-- ===== Commit 107 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: Use a subquery in FROM that will be pulled up, exercising recursion and interrupt check
SELECT * FROM (SELECT * FROM test_t1) AS subq WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (a INT, b INT);
INSERT INTO test_t2 VALUES (1, 2), (3, 4);

-- Execution: Use EXISTS with correlated subquery to trigger pull_up_sublinks recursion
SELECT * FROM test_t2 t1 WHERE EXISTS (SELECT 1 FROM test_t2 t2 WHERE t2.a = t1.a);

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

