-- ===== Commit 143 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_deadlock_part CASCADE;

-- Create partitioned table
CREATE TABLE test_deadlock_part (id INT PRIMARY KEY, val TEXT) PARTITION BY RANGE (id);

-- Create a partition
CREATE TABLE test_deadlock_part_1 PARTITION OF test_deadlock_part
    FOR VALUES FROM (1) TO (100);

-- Create an explicit partitioned index
CREATE INDEX test_deadlock_idx ON test_deadlock_part (val);

-- Execution
-- Dropping the partitioned index invokes the RemoveRelations code path and lock acquisition sequence
DROP INDEX test_deadlock_idx;

-- Teardown
DROP TABLE IF EXISTS test_deadlock_part CASCADE;

