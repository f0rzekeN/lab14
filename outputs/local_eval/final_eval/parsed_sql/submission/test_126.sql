-- ===== Commit 126 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Populate a table with sufficient size to interest parallel planners
DROP TABLE IF EXISTS test_shutdown_node CASCADE;
CREATE TABLE test_shutdown_node (id INT, val TEXT);
INSERT INTO test_shutdown_node SELECT g, md5(g::text) FROM generate_series(1, 50000) g;

-- Configure parameters to force parallel execution of gather nodes
SET force_parallel_mode = on;
SET max_parallel_workers_per_gather = 2;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;

-- Execution: Run aggregate query which spawns parallel plans, calling ExecShutdownNode_walker on end
SELECT sum(id) FROM test_shutdown_node;

-- Teardown
RESET force_parallel_mode;
RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
DROP TABLE IF EXISTS test_shutdown_node CASCADE;

