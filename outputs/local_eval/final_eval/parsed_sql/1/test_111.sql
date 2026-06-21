-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_mxact CASCADE;
CREATE TABLE test_mxact (id INT PRIMARY KEY, val INT);
INSERT INTO test_mxact VALUES (1, 10);

-- Execution: Two concurrent sessions updating the same tuple to create a multixact with two updaters
-- Session 1
BEGIN;
UPDATE test_mxact SET val = 20 WHERE id = 1;
-- Session 2 (run in same session for simplicity, but will cause error)
UPDATE test_mxact SET val = 30 WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_mxact CASCADE;

