-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Two simple tables
DROP TABLE IF EXISTS t_pullup_a CASCADE;
DROP TABLE IF EXISTS t_pullup_b CASCADE;
CREATE TABLE t_pullup_a (id INT, val INT);
CREATE TABLE t_pullup_b (id INT, val INT);

-- Execution:
-- 1. We put a multi-member UNION ALL inside a subquery to trigger the fast-path 'return;' in perform_pullup_replace_vars.
-- 2. We use a LEFT JOIN with a restriction 'b.val > 10' in the ON clause to force the creation of PlaceHolderVars,
--    which sets lastPHId != 0 and executes the refactored substitute_phv_relids conditional blocks.
-- 3. We use EXPLAIN (COSTS OFF) to run the planner without executing, ensuring maximum efficiency.
EXPLAIN (COSTS OFF)
SELECT *
FROM t_pullup_a a
LEFT JOIN (
    SELECT id, val FROM t_pullup_b WHERE id = 1
    UNION ALL
    SELECT id, val FROM t_pullup_b WHERE id = 2
    UNION ALL
    SELECT id, val FROM t_pullup_b WHERE id = 3
) b ON a.id = b.id AND b.val > 10;

-- Teardown
DROP TABLE t_pullup_a, t_pullup_b CASCADE;

