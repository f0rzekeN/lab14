-- ===== Commit 144 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_startup_xlog CASCADE;
CREATE TABLE test_startup_xlog (id INT);

-- Execution
-- Generate series of inserts to write WAL records
INSERT INTO test_startup_xlog SELECT generate_series(1, 1000);

-- Force a checkpoint to update control file checkpoints and redo rec pointers
CHECKPOINT;

-- Teardown
DROP TABLE IF EXISTS test_startup_xlog CASCADE;

