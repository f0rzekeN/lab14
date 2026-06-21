-- ===== Commit 128 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_part_t1 CASCADE;
CREATE TABLE test_part_t1 (a INT, b INT) PARTITION BY RANGE (a);
CREATE TABLE test_part_t1_p1 PARTITION OF test_part_t1 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_part_t1_p2 PARTITION OF test_part_t1 FOR VALUES FROM (100) TO (200);
INSERT INTO test_part_t1 VALUES (50, 1), (150, 2);

-- Execution: Create a partitioned index that should match existing child indexes (none initially, but tests the new code path)
CREATE INDEX test_part_idx1 ON test_part_t1 (a);

-- Teardown
DROP TABLE IF EXISTS test_part_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_part_t2 CASCADE;
CREATE TABLE test_part_t2 (a INT, b INT) PARTITION BY RANGE (a);
CREATE TABLE test_part_t2_p1 PARTITION OF test_part_t2 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_part_t2_p2 PARTITION OF test_part_t2 FOR VALUES FROM (100) TO (200);
-- Create child index first
CREATE INDEX test_part_t2_p1_idx ON test_part_t2_p1 (a);
INSERT INTO test_part_t2 VALUES (50, 1), (150, 2);

-- Execution: Create partitioned index that should match and absorb the child index
CREATE INDEX test_part_idx2 ON test_part_t2 (a);

-- Teardown
DROP TABLE IF EXISTS test_part_t2 CASCADE;

