-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
SET enable_hashagg = off;
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());
RESET enable_hashagg;

