-- ===== Commit 141 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_partition_routing CASCADE;
CREATE TABLE test_partition_routing (id INT, val TEXT) PARTITION BY RANGE (id);

CREATE TABLE test_partition_routing_1 PARTITION OF test_partition_routing
    FOR VALUES FROM (1) TO (10);
CREATE TABLE test_partition_routing_2 PARTITION OF test_partition_routing
    FOR VALUES FROM (10) TO (20);

-- Execution
-- Inserting rows triggers tuple routing and execution partition logic
INSERT INTO test_partition_routing VALUES (5, 'part1');
INSERT INTO test_partition_routing VALUES (15, 'part2');

-- Teardown
DROP TABLE IF EXISTS test_partition_routing CASCADE;

