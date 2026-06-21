-- ===== Commit 138 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE MATERIALIZED VIEW mv_test1 AS SELECT 1 AS col;

-- === Main Test ===
REFRESH MATERIALIZED VIEW mv_test1;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE MATERIALIZED VIEW mv_test2 AS SELECT generate_series(1,10) AS col;
CREATE UNIQUE INDEX ON mv_test2(col);

-- === Main Test ===
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_test2;

-- === Cleanup ===

-- --- Test Case 3 ---
-- === Initialization ===
CREATE MATERIALIZED VIEW mv_test3 AS SELECT 1 AS col;

-- === Main Test ===
REFRESH MATERIALIZED VIEW mv_test3 WITH NO DATA;

-- === Cleanup ===

