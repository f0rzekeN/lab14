-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_parallel CASCADE;
CREATE TABLE test_parallel (id INT);
INSERT INTO test_parallel SELECT generate_series(1, 10000);

-- Bypass compilation body verification on create to defer syntax parsing until execution time
SET check_function_bodies = off;

DROP FUNCTION IF EXISTS faulty_func(INT);
CREATE FUNCTION faulty_func(val INT) RETURNS INT AS $$
BEGIN
    -- Intentionally placed syntax error
    RETURN val + * 5;
END;
$$ LANGUAGE plpgsql PARALLEL SAFE;

-- Force aggressive parallelization so execution is dispatched to parallel workers
SET force_parallel_mode = on;
SET max_parallel_workers_per_gather = 2;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;

-- Execution
-- Executing the query triggers compilation inside parallel workers (which lack an ActivePortal)
-- We expect a clean, non-crashing syntax error transposing path
SELECT faulty_func(id) FROM test_parallel WHERE id = 1;

-- Teardown
RESET force_parallel_mode;
RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
SET check_function_bodies = on;
DROP FUNCTION IF EXISTS faulty_func(INT);
DROP TABLE IF EXISTS test_parallel CASCADE;

