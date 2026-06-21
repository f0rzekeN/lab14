-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
SELECT 1;

-- --- Test Case 2 ---
SET enable_hashagg = off;
DROP TABLE IF EXISTS ma_106_grouping_sets CASCADE;
CREATE TABLE ma_106_grouping_sets (a int, b int, v int);
INSERT INTO ma_106_grouping_sets
SELECT i % 3, i % 5, i FROM generate_series(1, 60) AS g(i);
EXPLAIN (COSTS OFF)
SELECT a, b, count(*)
FROM ma_106_grouping_sets
GROUP BY GROUPING SETS ((), (a), (a, b))
ORDER BY a NULLS FIRST, b NULLS FIRST;
SELECT a, b, count(*)
FROM ma_106_grouping_sets
GROUP BY GROUPING SETS ((), (a), (a, b))
ORDER BY a NULLS FIRST, b NULLS FIRST;
RESET enable_hashagg;
DROP TABLE IF EXISTS ma_106_grouping_sets CASCADE;

