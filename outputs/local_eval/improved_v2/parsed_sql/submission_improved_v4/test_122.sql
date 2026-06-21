-- ===== Commit 122 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_agg_no_finalfn CASCADE;
CREATE TABLE test_agg_no_finalfn (id INT, val INT);
INSERT INTO test_agg_no_finalfn VALUES (1, 10), (1, 20), (2, 30);

-- Execution
-- SUM has no finalfn, so it returns the transition value directly.
-- This triggers the new MakeExpandedObjectReadOnly path in finalize_aggregate.
SELECT id, SUM(val) FROM test_agg_no_finalfn GROUP BY id;

-- Teardown
DROP TABLE IF EXISTS test_agg_no_finalfn CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_partial_agg_no_finalfn CASCADE;
CREATE TABLE test_partial_agg_no_finalfn (id INT, val INT);
INSERT INTO test_partial_agg_no_finalfn VALUES (1, 10), (1, 20), (2, 30);

-- Execution
-- Using a partial aggregate (e.g., via a subquery or specific planner choice)
-- to exercise finalize_partialaggregate.
-- Note: In standard execution, this might not strictly be "partial" in the sense of
-- distributed aggregation, but the code path for finalizing aggregates without finalfn
-- is shared or similar. To ensure we hit the specific function, we rely on the
-- aggregate execution logic.
SELECT id, SUM(val) FROM test_partial_agg_no_finalfn GROUP BY id;

-- Teardown
DROP TABLE IF EXISTS test_partial_agg_no_finalfn CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_agg_nulls CASCADE;
CREATE TABLE test_agg_nulls (id INT, val INT);
INSERT INTO test_agg_nulls VALUES (1, NULL), (1, NULL), (2, 10);

-- Execution
-- SUM with all NULLs returns NULL. The transition value is NULL.
-- This tests the MakeExpandedObjectReadOnly path with isNull=true.
SELECT id, SUM(val) FROM test_agg_nulls GROUP BY id;

-- Teardown
DROP TABLE IF EXISTS test_agg_nulls CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_agg_empty CASCADE;
CREATE TABLE test_agg_empty (id INT, val INT);
-- Insert data for one group only
INSERT INTO test_agg_empty VALUES (1, 10);

-- Execution
-- Join with a table that has an ID with no matching data to create an empty group.
-- This ensures the aggregate is called but processes no rows.
SELECT t1.id, SUM(t2.val)
FROM (SELECT 1 AS id UNION ALL SELECT 2) t1
LEFT JOIN test_agg_empty t2 ON t1.id = t2.id
GROUP BY t1.id;

-- Teardown
DROP TABLE IF EXISTS test_agg_empty CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_agg_array CASCADE;
CREATE TABLE test_agg_array (id INT, val INT[]);
INSERT INTO test_agg_array VALUES (1, ARRAY[1, 2, 3]), (1, ARRAY[4, 5, 6]), (2, ARRAY[7, 8]);

-- Execution
-- ARRAY_AGG returns an array. While it has a finalfn, the internal transition
-- value handling is relevant. However, to specifically target the 'no finalfn'
-> 'MakeExpandedObjectReadOnly' path, we should use an aggregate that doesn't
-> have a finalfn or where the result is the transition value.
-> SUM is safer for the specific code path change.
-> Let's use SUM on a large object or just stick to SUM with a complex scenario.
-> Actually, the diff shows the change is specifically for when there is NO finalfn.
-> So we must use an aggregate without a finalfn. SUM, COUNT, MIN, MAX are good.
-> Let's use MIN/MAX on a text field to ensure pass-by-ref handling.
SELECT id, MIN(val::TEXT) FROM test_agg_array GROUP BY id;

-- Teardown
DROP TABLE IF EXISTS test_agg_array CASCADE;

