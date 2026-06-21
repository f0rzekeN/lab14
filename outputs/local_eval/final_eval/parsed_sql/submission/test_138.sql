-- ===== Commit 138 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP MATERIALIZED VIEW IF EXISTS test_mv CASCADE;
DROP TABLE IF EXISTS test_mv_tab CASCADE;
CREATE TABLE test_mv_tab (id INT UNIQUE, val TEXT);
INSERT INTO test_mv_tab VALUES (1, 'a'), (2, 'b');

-- Create materialized view and support unique index for concurrent updates
CREATE MATERIALIZED VIEW test_mv AS SELECT * FROM test_mv_tab;
CREATE UNIQUE INDEX test_mv_idx ON test_mv (id);

-- Execution
-- Standard refresh
REFRESH MATERIALIZED VIEW test_mv;

-- Concurrent refresh
REFRESH MATERIALIZED VIEW CONCURRENTLY test_mv;

-- Teardown
DROP MATERIALIZED VIEW IF EXISTS test_mv CASCADE;
DROP TABLE IF EXISTS test_mv_tab CASCADE;

