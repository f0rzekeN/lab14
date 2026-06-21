-- ===== Commit 107 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_deep_subq CASCADE;
CREATE TABLE test_deep_subq (id INT, val INT);
INSERT INTO test_deep_subq SELECT generate_series(1, 10), generate_series(1, 10);

-- Execution
-- This query creates a structure that triggers pull_up_subqueries_recurse.
-- The recursion depth is limited by the table structure, but it exercises the new checks.
SELECT * FROM test_deep_subq t1
WHERE t1.id IN (
    SELECT t2.id FROM test_deep_subq t2
    WHERE t2.val IN (
        SELECT t3.id FROM test_deep_subq t3
        WHERE t3.val = 1
    )
);

-- Teardown
DROP TABLE IF EXISTS test_deep_subq CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_sublinks CASCADE;
CREATE TABLE test_sublinks (id INT, data TEXT);
INSERT INTO test_sublinks SELECT generate_series(1, 5), 'test';

-- Execution
-- Correlated sublinks trigger pull_up_sublinks_jointree_recurse.
SELECT * FROM test_sublinks t1
WHERE EXISTS (
    SELECT 1 FROM test_sublinks t2
    WHERE t2.id = t1.id
    AND t2.data = (
        SELECT t3.data FROM test_sublinks t3 WHERE t3.id = t1.id LIMIT 1
    )
);

-- Teardown
DROP TABLE IF EXISTS test_sublinks CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_union_all CASCADE;
CREATE TABLE test_union_all (id INT);
INSERT INTO test_union_all VALUES (1), (2), (3);

-- Execution
-- Nested UNION ALL structures trigger is_simple_union_all_recurse.
SELECT * FROM (
    SELECT id FROM test_union_all
    UNION ALL
    SELECT id FROM test_union_all
    UNION ALL
    SELECT id FROM (
        SELECT id FROM test_union_all
        UNION ALL
        SELECT id FROM test_union_all
    ) sub
) combined;

-- Teardown
DROP TABLE IF EXISTS test_union_all CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_empty CASCADE;
CREATE TABLE test_empty (id INT);
-- No data inserted

-- Execution
-- Queries against empty tables should still traverse the jointree logic.
SELECT * FROM test_empty t1
WHERE t1.id IN (
    SELECT t2.id FROM test_empty t2
    WHERE t2.id IN (
        SELECT t3.id FROM test_empty t3
    )
);

-- Teardown
DROP TABLE IF EXISTS test_empty CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_complex_join CASCADE;
CREATE TABLE test_complex_join (id INT, ref_id INT);
INSERT INTO test_complex_join SELECT generate_series(1, 100), generate_series(1, 100);

-- Execution
-- A complex query with multiple subqueries in the FROM and WHERE clauses.
SELECT t1.id, t2.id
FROM test_complex_join t1
JOIN (
    SELECT id FROM test_complex_join WHERE id > 50
) t2 ON t1.id = t2.id
WHERE t1.ref_id IN (
    SELECT id FROM test_complex_join WHERE ref_id < 50
)
AND EXISTS (
    SELECT 1 FROM test_complex_join t3 WHERE t3.id = t1.id
);

-- Teardown
DROP TABLE IF EXISTS test_complex_join CASCADE;

