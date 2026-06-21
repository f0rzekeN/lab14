-- ===== Commit 135 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP VIEW IF EXISTS test_view_col CASCADE;
DROP VIEW IF EXISTS test_view_col_sub CASCADE;
DROP VIEW IF EXISTS test_view_col_set CASCADE;
DROP TABLE IF EXISTS test_col_tab CASCADE;

CREATE TABLE test_col_tab (id INT, val INT);
INSERT INTO test_col_tab VALUES (1, 10);

-- Execution
-- 1. Create views with expressions that generate default column names
CREATE VIEW test_view_col AS
  SELECT id + 1, (SELECT val FROM test_col_tab WHERE id = t.id) FROM test_col_tab t;

-- 2. Create view with a subquery in the FROM clause
CREATE VIEW test_view_col_sub AS
  SELECT * FROM (SELECT id + 2, val + 3 FROM test_col_tab) AS sub;

-- 3. Create view with a UNION set operation
CREATE VIEW test_view_col_set AS
  SELECT id + 4 FROM test_col_tab UNION ALL SELECT val + 5 FROM test_col_tab;

-- Retrieve view definitions to trigger ruleutils.c deparsing logic
SELECT pg_get_viewdef('test_view_col'::regclass, true);
SELECT pg_get_viewdef('test_view_col_sub'::regclass, true);
SELECT pg_get_viewdef('test_view_col_set'::regclass, true);

-- Teardown
DROP VIEW IF EXISTS test_view_col CASCADE;
DROP VIEW IF EXISTS test_view_col_sub CASCADE;
DROP VIEW IF EXISTS test_view_col_set CASCADE;
DROP TABLE IF EXISTS test_col_tab CASCADE;

