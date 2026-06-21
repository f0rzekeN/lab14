-- ===== Commit 103 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a partitioned table
DROP TABLE IF EXISTS test_repl_invalid CASCADE;
CREATE TABLE test_repl_invalid (id INT NOT NULL) PARTITION BY LIST (id);

-- Execution 1: Create an INVALID index legally using 'ON ONLY'
CREATE UNIQUE INDEX test_repl_idx ON ONLY test_repl_invalid (id);

-- Execution 2: Set replica identity using this invalid index.
-- This exactly triggers the commit's core logic!
ALTER TABLE test_repl_invalid REPLICA IDENTITY USING INDEX test_repl_idx;

-- Execution 3: To cover the index_set_state_flags path in index.c, use CONCURRENTLY
-- CONCURRENTLY operations alter the indisvalid and indisclustered flags
DROP INDEX CONCURRENTLY test_repl_idx;

-- Teardown
DROP TABLE test_repl_invalid CASCADE;

