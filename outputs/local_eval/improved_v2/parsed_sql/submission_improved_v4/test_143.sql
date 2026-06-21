-- ===== Commit 143 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_parted_idx_parent CASCADE;
DROP TABLE IF EXISTS test_parted_idx_child1 CASCADE;
DROP TABLE IF EXISTS test_parted_idx_child2 CASCADE;

CREATE TABLE test_parted_idx_parent (id int, data text) PARTITION BY RANGE (id);
CREATE TABLE test_parted_idx_child1 PARTITION OF test_parted_idx_parent FOR VALUES FROM (1) TO (100);
CREATE TABLE test_parted_idx_child2 PARTITION OF test_parted_idx_parent FOR VALUES FROM (100) TO (200);

-- Create a partitioned index
CREATE INDEX idx_parted ON test_parted_idx_parent (id);

-- Execution: Drop the partitioned index. This triggers the new logic in RemoveRelations
-- to lock child tables (test_parted_idx_child1, test_parted_idx_child2) before locking
-- the child indexes, preventing potential deadlocks.
DROP INDEX idx_parted;

-- Teardown
DROP TABLE IF EXISTS test_parted_idx_parent CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_parted_idx_conc_parent CASCADE;
DROP TABLE IF EXISTS test_parted_idx_conc_child1 CASCADE;

CREATE TABLE test_parted_idx_conc_parent (id int, data text) PARTITION BY RANGE (id);
CREATE TABLE test_parted_idx_conc_child1 PARTITION OF test_parted_idx_conc_parent FOR VALUES FROM (1) TO (100);

-- Create a partitioned index
CREATE INDEX idx_parted_conc ON test_parted_idx_conc_parent (id);

-- Execution: Attempt to drop the partitioned index concurrently.
-- This should trigger the error: "cannot drop partitioned index concurrently"
-- as checked in the modified RemoveRelations function.
DROP INDEX CONCURRENTLY idx_parted_conc;

-- Teardown
DROP TABLE IF EXISTS test_parted_idx_conc_parent CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_plain_idx_parent CASCADE;

CREATE TABLE test_plain_idx_parent (id int, data text);
INSERT INTO test_plain_idx_parent VALUES (1, 'test');

-- Create a plain index
CREATE INDEX idx_plain ON test_plain_idx_parent (id);

-- Execution: Drop the plain index. This exercises the standard path in
-- RangeVarCallbackForDropRelation and RemoveRelations, ensuring the
-- refactoring didn't break normal index drops.
DROP INDEX idx_plain;

-- Teardown
DROP TABLE IF EXISTS test_plain_idx_parent CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_many_parts_parent CASCADE;

CREATE TABLE test_many_parts_parent (id int, data text) PARTITION BY RANGE (id);

-- Create multiple partitions
CREATE TABLE test_many_parts_p1 PARTITION OF test_many_parts_parent FOR VALUES FROM (1) TO (10);
CREATE TABLE test_many_parts_p2 PARTITION OF test_many_parts_parent FOR VALUES FROM (10) TO (20);
CREATE TABLE test_many_parts_p3 PARTITION OF test_many_parts_parent FOR VALUES FROM (20) TO (30);
CREATE TABLE test_many_parts_p4 PARTITION OF test_many_parts_parent FOR VALUES FROM (30) TO (40);
CREATE TABLE test_many_parts_p5 PARTITION OF test_many_parts_parent FOR VALUES FROM (40) TO (50);

-- Create a partitioned index
CREATE INDEX idx_many_parts ON test_many_parts_parent (id);

-- Execution: Drop the partitioned index. This exercises the new code path
-- that traverses the inheritance tree to lock all child tables.
DROP INDEX idx_many_parts;

-- Teardown
DROP TABLE IF EXISTS test_many_parts_parent CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_empty_parts_parent CASCADE;

CREATE TABLE test_empty_parts_parent (id int, data text) PARTITION BY RANGE (id);

-- Create a partitioned index on a table with no partitions
CREATE INDEX idx_empty_parts ON test_empty_parts_parent (id);

-- Execution: Drop the partitioned index. This exercises the code path
-- where find_all_inheritors is called but returns no child tables.
DROP INDEX idx_empty_parts;

-- Teardown
DROP TABLE IF EXISTS test_empty_parts_parent CASCADE;

-- --- Test Case 6 ---
DROP TABLE IF EXISTS ma_143_wrong_drop CASCADE;
CREATE TABLE ma_143_wrong_drop (id int PRIMARY KEY, val int);
CREATE INDEX ma_143_wrong_drop_val_idx ON ma_143_wrong_drop (val);
DROP TABLE ma_143_wrong_drop_val_idx;
DROP TABLE IF EXISTS ma_143_wrong_drop CASCADE;

