-- ===== Commit 110 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create two simple tables
DROP TABLE IF EXISTS t1_useless CASCADE;
DROP TABLE IF EXISTS t2_useless CASCADE;
CREATE TABLE t1_useless (id INT);
CREATE TABLE t2_useless (id INT, val INT);
INSERT INTO t1_useless VALUES (1);
INSERT INTO t2_useless VALUES (1, 20);

-- Execution:
-- 1. We LEFT JOIN t1_useless and t2_useless (making t2_useless.val a nullable-side column).
-- 2. We use a WHERE EXISTS (SELECT 1 WHERE t2_useless.val > 10) subquery.
--    This is a Semi-Join whose RHS is a dummy relation (SELECT 1).
-- 3. The query compiler creates a PlaceHolderVar for t2_useless.val inside the semijoin's qual.
-- 4. During optimization, remove_useless_results_recurse is called to clean up the dummy table,
--    and it safely bypasses the removed Assert without crashing the database.
EXPLAIN (COSTS OFF)
SELECT *
FROM t1_useless
LEFT JOIN t2_useless ON t1_useless.id = t2_useless.id
WHERE EXISTS (
    SELECT 1 WHERE t2_useless.val > 10
);

-- Teardown
DROP TABLE t1_useless, t2_useless CASCADE;

