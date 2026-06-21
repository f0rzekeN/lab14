-- ===== Commit 109 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create partitioned inner table and normal outer table
DROP TABLE IF EXISTS t1_memo CASCADE;
DROP TABLE IF EXISTS t2_memo CASCADE;

CREATE TABLE t1_memo (id INT, val INT) PARTITION BY LIST (id);
CREATE TABLE t1_memo_p1 PARTITION OF t1_memo FOR VALUES IN (1);
CREATE TABLE t1_memo_p2 PARTITION OF t1_memo FOR VALUES IN (2);

-- Create unique indexes on partitions to facilitate parameterized index scans
CREATE UNIQUE INDEX t1_memo_p1_idx ON t1_memo_p1 (val);
CREATE UNIQUE INDEX t1_memo_p2_idx ON t1_memo_p2 (val);

CREATE TABLE t2_memo (id INT, val INT);

-- Insert small amount of data to make statistics planning look natural
INSERT INTO t1_memo VALUES (1, 10), (2, 20);
INSERT INTO t2_memo VALUES (1, 10), (2, 20);

-- Execution:
-- 1. Disable hash and merge joins to force NestLoop path generation.
-- 2. Enable memoize so the planner puts a T_Memoize path node on top of partition index scans.
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_memoize = on;

-- 3. EXPLAIN ANALYZE forces the planner to go through full path parameterization translation
--    for the partitioned table join, triggering reparameterize_path() on the MemoizePath recursively!
EXPLAIN (ANALYZE, COSTS OFF)
SELECT *
FROM t2_memo JOIN t1_memo ON t1_memo.val = t2_memo.val;

-- Teardown
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_memoize;
DROP TABLE t1_memo, t2_memo CASCADE;

