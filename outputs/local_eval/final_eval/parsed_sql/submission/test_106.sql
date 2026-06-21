-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a basic table with some data
DROP TABLE IF EXISTS test_empty_gset CASCADE;
CREATE TABLE test_empty_gset (a INT, b INT, c INT);
INSERT INTO test_empty_gset VALUES (1, 10, 100), (2, 20, 200);

-- Execution 1: Explicit empty grouping set '()'
-- This forces phasedata->gset_lengths[i] to be exactly 0, triggering the added C code.
SELECT a, b, sum(c)
FROM test_empty_gset
GROUP BY GROUPING SETS ((a, b), ());

-- Execution 2: CUBE which implicitly generates combinatorial grouping sets including the empty set ()
SELECT a, b, sum(c)
FROM test_empty_gset
GROUP BY CUBE (a, b);

-- Execution 3: ROLLUP which also generates the empty grouping set () for grand total
SELECT a, sum(c)
FROM test_empty_gset
GROUP BY ROLLUP (a);

-- Teardown
DROP TABLE test_empty_gset CASCADE;

