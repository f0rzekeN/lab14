-- ===== Commit 149 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Base tables, rewrite rule, and view using the same relation type
DROP TABLE IF EXISTS dummy_table CASCADE;
DROP TABLE IF EXISTS dst_table CASCADE;
DROP VIEW IF EXISTS v_row_compare CASCADE;

CREATE TABLE dummy_table (id INT, val TEXT);
CREATE TABLE dst_table (col dummy_table);
CREATE RULE r1 AS ON INSERT TO dummy_table DO INSTEAD
  INSERT INTO dst_table VALUES (NEW);
CREATE VIEW v_row_compare AS
  SELECT t_a.id FROM dummy_table t_a, dummy_table t_b
  WHERE ROW(t_a) > ROW(t_b);

-- Execution: Trigger get_rule_list_toplevel via deparsing
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'r1';
SELECT pg_get_viewdef('v_row_compare'::regclass);

-- Teardown
DROP VIEW v_row_compare;
DROP TABLE dummy_table, dst_table CASCADE;

