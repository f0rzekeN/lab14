-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
SET enable_hashagg = off;
CREATE TABLE test_grp (a INT, b INT);
INSERT INTO test_grp SELECT i, i%5 FROM generate_series(1,200) i;

-- Execution: GROUPING SETS with empty grouping set triggers length==0 path in ExecInitAgg (AGG_SORTED strategy)
SELECT a, count(*) FROM test_grp GROUP BY GROUPING SETS (a, ());
SELECT a, b, count(*) FROM test_grp GROUP BY GROUPING SETS ((a,b), a, ());

-- Teardown
RESET enable_hashagg;

