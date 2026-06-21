-- ===== Commit 137 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS zero_col_tab CASCADE;
CREATE TABLE zero_col_tab (a int);
ALTER TABLE zero_col_tab DROP COLUMN a;  -- now zero columns
INSERT INTO zero_col_tab DEFAULT VALUES;

-- Execution: use VALUES with zero-column table reference
SELECT * FROM (VALUES ((SELECT * FROM zero_col_tab))) AS v;

-- Teardown
DROP TABLE IF EXISTS zero_col_tab CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS empty_tab CASCADE;
CREATE TABLE empty_tab (x int);
ALTER TABLE empty_tab DROP COLUMN x;  -- zero columns
INSERT INTO empty_tab DEFAULT VALUES;

-- Execution: VALUES with zero-column subquery
SELECT * FROM (VALUES ((SELECT * FROM empty_tab))) AS v;

-- Teardown
DROP TABLE IF EXISTS empty_tab CASCADE;

