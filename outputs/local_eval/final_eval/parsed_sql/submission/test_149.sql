-- ===== Commit 149 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP VIEW IF EXISTS test_wholerow_view1 CASCADE;
DROP VIEW IF EXISTS test_wholerow_view2 CASCADE;
DROP TABLE IF EXISTS test_wholerow_tab CASCADE;
CREATE TABLE test_wholerow_tab (id INT, val TEXT);

-- Create views to generate RowCompareExpr and VALUES with whole-row Vars
CREATE VIEW test_wholerow_view1 AS
  SELECT * FROM (VALUES (NULL::test_wholerow_tab)) s;

CREATE VIEW test_wholerow_view2 AS
  SELECT t1.* FROM test_wholerow_tab t1, test_wholerow_tab t2
  WHERE ROW(t1.*) > ROW(t2.*);

-- Execution
-- Deparse views using pg_get_viewdef to invoke get_rule_list_toplevel and formatting routines
SELECT pg_get_viewdef('test_wholerow_view1'::regclass, true);
SELECT pg_get_viewdef('test_wholerow_view2'::regclass, true);

-- Teardown
DROP VIEW IF EXISTS test_wholerow_view1 CASCADE;
DROP VIEW IF EXISTS test_wholerow_view2 CASCADE;
DROP TABLE IF EXISTS test_wholerow_tab CASCADE;

