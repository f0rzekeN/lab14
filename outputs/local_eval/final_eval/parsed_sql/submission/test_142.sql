-- ===== Commit 142 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP VIEW IF EXISTS test_deparse_subquery CASCADE;
DROP TABLE IF EXISTS test_deparse_tab CASCADE;
CREATE TABLE test_deparse_tab (id INT);

-- Create a view with a subquery in the FROM clause
CREATE VIEW test_deparse_subquery AS
  SELECT * FROM (SELECT id FROM test_deparse_tab) AS my_subquery_alias;

-- Execution
-- Deparse the view using pg_get_viewdef to invoke get_from_clause_item on SUBQUERY RTEs
SELECT pg_get_viewdef('test_deparse_subquery'::regclass, true);

-- Teardown
DROP VIEW IF EXISTS test_deparse_subquery CASCADE;
DROP TABLE IF EXISTS test_deparse_tab CASCADE;

