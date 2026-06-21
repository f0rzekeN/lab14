-- ===== Commit 138 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE MATERIALIZED VIEW test_mv_138 AS SELECT 1 AS col;
REFRESH MATERIALIZED VIEW test_mv_138;
DROP MATERIALIZED VIEW test_mv_138;

