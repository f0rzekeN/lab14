-- ===== Commit 113 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_endpoint_limit CASCADE;
CREATE TABLE test_endpoint_limit (
  id integer PRIMARY KEY,
  filler text
) WITH (fillfactor = 10);

-- Insert some survivor tuples so the index and stats are populated initially
INSERT INTO test_endpoint_limit SELECT i, 'survivor' FROM generate_series(1, 10) AS g(i);
ANALYZE test_endpoint_limit;

-- Create many dead extremal tuples spanning far more than 100 heap pages.
-- Inserting 5000 rows with fillfactor=10 guarantees it spans hundreds of pages.
BEGIN;
INSERT INTO test_endpoint_limit
SELECT 100000 + i, repeat('a', 100) FROM generate_series(1, 5000) AS g(i);
ROLLBACK;

-- Execution: Trigger the planner.
-- It needs the max value of 'id', so it scans the index backwards.
-- It will encounter 5000 dead tuples across > 100 pages and trigger the break.
EXPLAIN SELECT * FROM test_endpoint_limit WHERE id > 100000;

-- Teardown
DROP TABLE IF EXISTS test_endpoint_limit CASCADE;

