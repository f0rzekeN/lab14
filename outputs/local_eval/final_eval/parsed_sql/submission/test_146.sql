-- ===== Commit 146 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_mj_t1 CASCADE;
DROP TABLE IF EXISTS test_mj_t2 CASCADE;

CREATE TABLE test_mj_t1 (id INT PRIMARY KEY, val TEXT);
CREATE TABLE test_mj_t2 (id INT PRIMARY KEY, val TEXT);

INSERT INTO test_mj_t1 SELECT i, 'val' || i FROM generate_series(1, 100) i;
INSERT INTO test_mj_t2 SELECT i, 'val' || i FROM generate_series(1, 100) i;

-- Execution
-- Force the planner to select a merge join plan
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;

SELECT * FROM test_mj_t1 t1 JOIN test_mj_t2 t2 ON t1.id = t2.id;

-- Restore planner parameters
RESET enable_hashjoin;
RESET enable_nestloop;
RESET enable_mergejoin;

-- Teardown
DROP TABLE IF EXISTS test_mj_t1 CASCADE;
DROP TABLE IF EXISTS test_mj_t2 CASCADE;

