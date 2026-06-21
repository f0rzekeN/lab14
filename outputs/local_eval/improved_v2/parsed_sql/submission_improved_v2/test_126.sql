-- ===== Commit 126 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_shutdown_node CASCADE;
CREATE TABLE test_shutdown_node (id INT);
INSERT INTO test_shutdown_node SELECT generate_series(1, 10000);

SET max_parallel_workers_per_gather = 2;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;
SET force_parallel_mode = on;

EXPLAIN ANALYZE SELECT COUNT(*) FROM test_shutdown_node;

BEGIN;
DECLARE c_shutdown CURSOR FOR SELECT * FROM test_shutdown_node;
FETCH 10 FROM c_shutdown;
CLOSE c_shutdown;
COMMIT;

DROP TABLE IF EXISTS test_shutdown_node CASCADE;

