-- ===== Commit 106 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Force sort aggregation strategy to trigger phase state initialization logic
SET enable_hashagg = off;

-- Use built-in sequence to generate data, perfectly triggering the length==0 check
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());

-- Teardown
RESET enable_hashagg;

