-- ===== Commit 145 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_reorder_leak CASCADE;
CREATE TABLE test_reorder_leak (id INT PRIMARY KEY, p POINT);
INSERT INTO test_reorder_leak SELECT i, point(i, i) FROM generate_series(1, 100) i;

-- Create a GiST index to support distance sorting/reordering
CREATE INDEX test_reorder_gist ON test_reorder_leak USING gist (p);

-- Execution
-- Execute a lateral join query that forces GiST index scans with KNN sorting
-- and subsequent rescans of the reordering queue.
SELECT * FROM
  generate_series(1, 5) g
  CROSS JOIN LATERAL (
    SELECT * FROM test_reorder_leak
    ORDER BY p <-> point(g, g)
    LIMIT 3
  ) s;

-- Teardown
DROP TABLE IF EXISTS test_reorder_leak CASCADE;

