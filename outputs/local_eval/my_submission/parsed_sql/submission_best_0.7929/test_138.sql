-- ===== Commit 138 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE MATERIALIZED VIEW mv_test1 AS SELECT 1 AS col;

-- Execution
REFRESH MATERIALIZED VIEW mv_test1;

-- Teardown

-- --- Test Case 2 ---
-- Setup
CREATE MATERIALIZED VIEW mv_test2 AS SELECT generate_series(1,10) AS col;
CREATE UNIQUE INDEX ON mv_test2(col);

-- Execution
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_test2;

-- Teardown

-- --- Test Case 3 ---
-- Setup
CREATE MATERIALIZED VIEW mv_test3 AS SELECT 1 AS col;

-- Execution
REFRESH MATERIALIZED VIEW mv_test3 WITH NO DATA;

-- Teardown

