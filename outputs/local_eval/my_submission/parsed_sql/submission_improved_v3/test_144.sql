-- ===== Commit 144 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a simple table to ensure WAL activity
DROP TABLE IF EXISTS test_init CASCADE;
CREATE TABLE test_init (id INT);
INSERT INTO test_init VALUES (1);

-- Verify database is operational
SELECT * FROM test_init WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_init CASCADE;

-- --- Test Case 2 ---
-- Note: These settings would normally require restart for full effect
-- We test the SET operation paths without actual restart

-- Show current WAL level
SHOW wal_level;

-- Test archive_mode setting (cannot be changed without restart in some cases)
SHOW archive_mode;

-- Test restore_command display
SHOW restore_command;

-- These demonstrate the code paths for reading WAL-related settings

-- --- Test Case 3 ---
-- Test pg_is_in_recovery function
SELECT pg_is_in_recovery();

-- Test pg_control_checkpoint function to check WAL status
SELECT pg_control_checkpoint();

-- Test pg_control_system function for system identifier
SELECT pg_control_system();

-- These exercise the WAL recovery info gathering code paths

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS wal_gen_test CASCADE;
CREATE TABLE wal_gen_test (id INT PRIMARY KEY, data TEXT);

-- Generate various WAL records
INSERT INTO wal_gen_test VALUES (1, 'insert');
UPDATE wal_gen_test SET data = 'update' WHERE id = 1;
DELETE FROM wal_gen_test WHERE id = 1;
INSERT INTO wal_gen_test VALUES (2, 'final');

-- Create index to generate WAL
CREATE INDEX idx_wal_gen ON wal_gen_test (data);

-- Teardown
DROP TABLE wal_gen_test CASCADE;

