-- ===== Commit 122 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Build dataset with pass-by-ref datatypes (arrays and strings)
DROP TABLE IF EXISTS test_agg_ctx CASCADE;
CREATE TABLE test_agg_ctx (id INT, category TEXT, vals INT[]);
INSERT INTO test_agg_ctx VALUES
(1, 'A', ARRAY[1,2]),
(2, 'A', ARRAY[3,4]),
(3, 'B', ARRAY[5,6]);

-- Execution: Aggregation on array object triggers finalize_aggregate handling ref-types and expanded objects
SELECT category, array_agg(vals) FROM test_agg_ctx GROUP BY category;

-- Combine with string_agg grouping to cover string reference-handling paths
SELECT category, string_agg(category, ',') FROM test_agg_ctx GROUP BY category;

-- Teardown
DROP TABLE IF EXISTS test_agg_ctx CASCADE;

