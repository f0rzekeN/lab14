-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
SET enable_hashagg = off;
DROP TABLE IF EXISTS test_grp CASCADE;
CREATE TABLE test_grp (a INT, b INT);
INSERT INTO test_grp SELECT i, i%5 FROM generate_series(1,200) i;

-- Execution: GROUPING SETS with empty grouping set triggers length==0 path in ExecInitAgg (AGG_SORTED strategy)
SELECT a, count(*) FROM test_grp GROUP BY GROUPING SETS (a, ());
SELECT a, b, count(*) FROM test_grp GROUP BY GROUPING SETS ((a,b), a, ());

-- Teardown
DROP TABLE IF EXISTS test_grp CASCADE;
RESET enable_hashagg;

-- --- Test Case 2 ---
-- nodeAgg ExecInitAgg eqfunctions loop: empty grouping set length==0 -> continue (3574-3575)
-- requires the SORTED grouping-sets path
SET enable_hashagg = off;
CREATE TABLE b106t(a int, b int);
INSERT INTO b106t VALUES (1,10),(2,20),(1,30);
SELECT a, count(*) FROM b106t GROUP BY ROLLUP(a);
SELECT a, b, count(*) FROM b106t GROUP BY CUBE(a, b);
RESET enable_hashagg;
DROP TABLE b106t;

