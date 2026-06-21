-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Force sort aggregation strategy to trigger phase state initialization logic
SET enable_hashagg = off;

-- Use built-in sequence to generate data, perfectly triggering the length==0 check
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());

-- Additional grouping set combinations
SELECT a, b, count(*) FROM generate_series(1,3) AS a, generate_series(1,2) AS b GROUP BY GROUPING SETS ((a,b), a, b, ());

-- Teardown
RESET enable_hashagg;

