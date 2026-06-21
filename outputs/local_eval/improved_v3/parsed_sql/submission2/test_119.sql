-- ===== Commit 119 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a');

-- Create a view with RowExpr field selection to trigger field naming logic in ruleutils.c
CREATE VIEW v_row_expr_test AS
SELECT (ROW(id, label)).f1 AS field_val FROM graph_nodes;

-- Execution: Trigger deparsing which calls get_name_for_var_field
SELECT pg_get_viewdef('v_row_expr_test'::regclass);

-- Teardown
DROP VIEW v_row_expr_test;
DROP TABLE IF EXISTS graph_nodes CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS hierarchy CASCADE;
CREATE TABLE hierarchy(id int PRIMARY KEY, mgr_id int, name text);
INSERT INTO hierarchy VALUES (1, NULL, 'CEO'), (2, 1, 'VP1');

-- Create view with nested RowExpr
CREATE VIEW v_hierarchy_row AS
SELECT h1.id, (ROW(h1.name, h2.name)).f2 AS mgr_name
FROM hierarchy h1
LEFT JOIN hierarchy h2 ON h1.mgr_id = h2.id;

-- Execution: Trigger deparsing
SELECT pg_get_viewdef('v_hierarchy_row'::regclass);

-- Teardown
DROP VIEW v_hierarchy_row;
DROP TABLE IF EXISTS hierarchy CASCADE;

