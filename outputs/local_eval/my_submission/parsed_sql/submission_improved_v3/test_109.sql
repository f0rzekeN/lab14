-- ===== Commit 109 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS t_idx CASCADE;
DROP TABLE IF EXISTS t_dummy CASCADE;
DROP TABLE IF EXISTS t_part CASCADE;

CREATE TABLE t_idx (a int, b int);
CREATE INDEX ON t_idx (a);
CREATE TABLE t_dummy (a int);

CREATE TABLE t_part (a int, b int) PARTITION BY RANGE (a);
CREATE TABLE t_part_1 PARTITION OF t_part FOR VALUES FROM (0) TO (100) PARTITION BY RANGE (b);
CREATE TABLE t_part_1_1 PARTITION OF t_part_1 FOR VALUES FROM (0) TO (100);
CREATE TABLE t_part_2 PARTITION OF t_part FOR VALUES FROM (100) TO (200);

-- Use 10000 rows to force the cost model to choose Memoize for the inner side
INSERT INTO t_idx SELECT i%100, i%100 FROM generate_series(1, 10000) i;
INSERT INTO t_dummy SELECT i%100 FROM generate_series(1, 100) i;
INSERT INTO t_part_1_1 SELECT i%100, i%100 FROM generate_series(1, 100) i;
INSERT INTO t_part_2 SELECT i%100+100, i%100+100 FROM generate_series(1, 100) i;
ANALYZE t_idx, t_dummy, t_part;

-- Force nested loop join to create parameterized paths
SET enable_hashjoin = off;
SET enable_mergejoin = off;

-- Execution: The planner creates Append over Memoize, triggering reparameterize_path(T_Memoize)
EXPLAIN (COSTS OFF)
SELECT * FROM t_dummy JOIN
  (SELECT * FROM t_idx UNION ALL SELECT * FROM t_part) t
ON t_dummy.a = t.a;

SELECT count(*) FROM t_dummy JOIN
  (SELECT * FROM t_idx UNION ALL SELECT * FROM t_part) t
ON t_dummy.a = t.a;

-- Teardown
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS t_idx CASCADE;
DROP TABLE IF EXISTS t_dummy CASCADE;
DROP TABLE IF EXISTS t_part CASCADE;

