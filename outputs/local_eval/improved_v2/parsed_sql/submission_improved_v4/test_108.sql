-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_union_leaf CASCADE;
CREATE TABLE test_union_leaf (id INT, val TEXT);
INSERT INTO test_union_leaf SELECT generate_series(1, 100), 'test';

-- Execution
-- This query creates a UNION ALL with many members. The optimizer will pull them up.
-- The new code path optimizes the variable replacement for these specific appendrel children.
SELECT * FROM (
    SELECT id, val FROM test_union_leaf WHERE id = 1
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 2
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 3
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 4
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 5
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 6
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 7
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 8
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 9
    UNION ALL SELECT id, val FROM test_union_leaf WHERE id = 10
) sub;

-- Teardown
DROP TABLE IF EXISTS test_union_leaf CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_phv_subq CASCADE;
CREATE TABLE test_phv_subq (id INT, data TEXT);
INSERT INTO test_phv_subq SELECT generate_series(1, 10), 'data';

-- Execution
-- The scalar subquery in the SELECT list often results in PlaceHolderVars being created.
-- This ensures root->glob->lastPHId != 0, triggering the specific branch in pull_up_simple_subquery.
SELECT
    (SELECT count(*) FROM test_phv_subq t2 WHERE t2.id = t1.id) as cnt,
    t1.data
FROM test_phv_subq t1
WHERE t1.id = 1;

-- Teardown
DROP TABLE IF EXISTS test_phv_subq CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_no_phv_subq CASCADE;
CREATE TABLE test_no_phv_subq (id INT, val INT);
INSERT INTO test_no_phv_subq SELECT generate_series(1, 10), generate_series(1, 10);

-- Execution
-- A simple subquery pull-up without complex expressions that generate PHVs.
-- This should hit the branch where substitute_phv_relids is skipped.
SELECT * FROM (
    SELECT id, val FROM test_no_phv_subq WHERE id > 5
) sub;

-- Teardown
DROP TABLE IF EXISTS test_no_phv_subq CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_fix_relids_phv CASCADE;
CREATE TABLE test_fix_relids_phv (id INT, val TEXT);
INSERT INTO test_fix_relids_phv SELECT generate_series(1, 5), 'val';

-- Execution
-- Combining UNION ALL (appendrel) with a construct that likely generates PHVs (like a correlated subquery or complex join condition)
-- to ensure fix_append_rel_relids is called with lastPHId != 0.
SELECT * FROM (
    SELECT id, val FROM test_fix_relids_phv WHERE id = 1
    UNION ALL
    SELECT id, val FROM test_fix_relids_phv WHERE id = 2
) sub
WHERE sub.id IN (SELECT id FROM test_fix_relids_phv WHERE id = 1);

-- Teardown
DROP TABLE IF EXISTS test_fix_relids_phv CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_hasSubLinks_removal CASCADE;
CREATE TABLE test_hasSubLinks_removal (id INT, val INT);
INSERT INTO test_hasSubLinks_removal SELECT generate_series(1, 10), generate_series(1, 10);

-- Execution
-- A query with a subquery in the WHERE clause (which sets hasSubLinks in older versions)
-- combined with a pull-up scenario. The new code ignores hasSubLinks.
SELECT * FROM test_hasSubLinks_removal t1
WHERE t1.id = (SELECT max(id) FROM test_hasSubLinks_removal t2 WHERE t2.id < t1.id)
AND t1.id > 5;

-- Teardown
DROP TABLE IF EXISTS test_hasSubLinks_removal CASCADE;

