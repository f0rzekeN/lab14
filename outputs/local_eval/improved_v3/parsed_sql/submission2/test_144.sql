-- ===== Commit 144 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create an UNLOGGED table.
-- This interacts with ResetUnloggedRelations(UNLOGGED_RELATION_INIT)
-- which is called inside StartupXLOG() if the platform performs an internal restart.
DROP TABLE IF EXISTS test_startup_unlogged CASCADE;
CREATE UNLOGGED TABLE test_startup_unlogged (id INT PRIMARY KEY, val TEXT);

-- Generate some data
INSERT INTO test_startup_unlogged SELECT g, 'data_' || g FROM generate_series(1, 100) g;

-- Execution: Force a checkpoint to update pg_control file states
-- (minRecoveryPoint, checkPointLoc) which are intensely read during StartupXLOG().
CHECKPOINT;

-- Perform simple DML to ensure WAL is moving
UPDATE test_startup_unlogged SET val = 'updated' WHERE id <= 10;

-- Verify data to ensure the session remains active and successful
SELECT count(*) FROM test_startup_unlogged;

-- Teardown
DROP TABLE test_startup_unlogged CASCADE;

