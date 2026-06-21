-- ===== Commit 122 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a table with enough data to optionally trigger parallelism later
DROP TABLE IF EXISTS test_agg_ref CASCADE;
CREATE TABLE test_agg_ref (id int, val text, num numeric);
INSERT INTO test_agg_ref SELECT i % 10, 'text_val_' || i, i::numeric * 1.5 FROM generate_series(1, 2000) i;

-- Execution 1: Standard Aggregation (Hits finalize_aggregate)
-- max(text) and sum(numeric) transition functions do not have finalfns.
SELECT max(val), sum(num), min(val) FROM test_agg_ref;

-- Execution 2: Group By Aggregation (HashAgg / GroupAgg)
SELECT id, max(val), sum(num) FROM test_agg_ref GROUP BY id;

-- --- Test Case 2 ---
-- Force parallel query execution to trigger partial aggregation
SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;

-- Execution 3: Parallel Partial Aggregation
EXPLAIN SELECT max(val), sum(num) FROM test_agg_ref;
SELECT max(val), sum(num) FROM test_agg_ref;

-- Reset GUCs
RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
RESET min_parallel_table_scan_size;

-- --- Test Case 3 ---
-- Execution 4: Window function aggregation
SELECT id, max(val) OVER (PARTITION BY id), sum(num) OVER (PARTITION BY id) FROM test_agg_ref limit 10;

-- Teardown
DROP TABLE IF EXISTS test_agg_ref CASCADE;

