-- ===== Commit 129 =====
-- Source:  - 

-- --- Test Case 1 ---
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner CASCADE;

CREATE TABLE t_outer (id int);
INSERT INTO t_outer VALUES (1);

CREATE TABLE t_inner (id int);
INSERT INTO t_inner VALUES (1);

EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(padding) FROM t_outer t1
LEFT JOIN (SELECT id, CAST(id::text AS char(5000000)) as padding FROM t_inner) t2
ON t1.id = t2.id;

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner CASCADE;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

