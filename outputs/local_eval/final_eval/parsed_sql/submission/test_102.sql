-- ===== Commit 102 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS t1_opt CASCADE;
DROP TABLE IF EXISTS t2_opt CASCADE;
DROP TABLE IF EXISTS t3_opt CASCADE;
CREATE TABLE t1_opt (a int);
CREATE TABLE t2_opt (b int);
CREATE TABLE t3_opt (c int, d int);
INSERT INTO t1_opt VALUES (1), (2);
INSERT INTO t2_opt VALUES (1), (2);
INSERT INTO t3_opt VALUES (1, 1), (2, 2);

-- Execution: Force NestLoop parameterized path
-- We disable hash and merge joins to force the planner into try_nestloop_path
SET enable_hashjoin = off;
SET enable_mergejoin = off;

-- The query uses a FULL JOIN, and a LATERAL subquery that references BOTH t1_opt and t2_opt.
-- This exactly matches Tom Lane's description: "parameterization based on Vars from several relations" crossing an outer join.
EXPLAIN (ANALYZE, COSTS OFF)
SELECT *
FROM t1_opt
FULL JOIN t2_opt ON t1_opt.a = t2_opt.b
LEFT JOIN LATERAL (
    SELECT * FROM t3_opt
    WHERE t3_opt.c = t1_opt.a AND t3_opt.d = t2_opt.b
) s ON true;

-- Execution 2: Another variant using EXISTS with outer joins to trigger deep param info checks
EXPLAIN (ANALYZE, COSTS OFF)
SELECT * FROM t1_opt
WHERE EXISTS (
    SELECT 1 FROM t2_opt
    LEFT JOIN t3_opt ON t2_opt.b = t3_opt.c
    WHERE t2_opt.b = t1_opt.a AND t3_opt.d = t1_opt.a
);

-- Teardown
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE t1_opt, t2_opt, t3_opt CASCADE;

