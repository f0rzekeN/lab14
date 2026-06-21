-- ===== Commit 107 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: A simple table for planning (no data needed as we only plan)
DROP TABLE IF EXISTS test_prep CASCADE;
CREATE TABLE test_prep (id INT);

-- Execution 1: Trigger pull_up_subqueries_recurse
-- Deeply nested FROM subqueries force the optimizer to recursively pull them up.
EXPLAIN (COSTS OFF)
SELECT * FROM (
    SELECT * FROM (
        SELECT * FROM (
            SELECT * FROM (
                SELECT * FROM test_prep
            ) AS s4
        ) AS s3
    ) AS s2
) AS s1;

-- Execution 2: Trigger pull_up_sublinks_jointree_recurse
-- Deeply nested IN sublinks force the optimizer into recursive jointree traversal.
EXPLAIN (COSTS OFF)
SELECT * FROM test_prep WHERE id IN (
    SELECT id FROM test_prep WHERE id IN (
        SELECT id FROM test_prep WHERE id IN (
            SELECT id FROM test_prep
        )
    )
);

-- Execution 3: Trigger is_simple_union_all_recurse
-- A multi-way UNION ALL creates a binary tree of SetOperationStmts, forcing recursive checks.
EXPLAIN (COSTS OFF)
SELECT * FROM (
    SELECT * FROM test_prep
    UNION ALL
    SELECT * FROM test_prep
    UNION ALL
    SELECT * FROM test_prep
    UNION ALL
    SELECT * FROM test_prep
) AS union_all_tree;

-- Teardown
DROP TABLE test_prep CASCADE;

