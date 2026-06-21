-- ===== Commit 119 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a');

CREATE VIEW v_row_expr_test AS
SELECT (ROW(id, label)).f1 AS field_val FROM graph_nodes;

SELECT pg_get_viewdef('v_row_expr_test'::regclass);

DROP VIEW v_row_expr_test;
DROP TABLE IF EXISTS graph_nodes CASCADE;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS hierarchy CASCADE;
CREATE TABLE hierarchy(id int PRIMARY KEY, mgr_id int, name text);
INSERT INTO hierarchy VALUES (1, NULL, 'CEO'), (2, 1, 'VP1');

CREATE VIEW v_hierarchy_row AS
SELECT h1.id, (ROW(h1.name, h2.name)).f2 AS mgr_name
FROM hierarchy h1
LEFT JOIN hierarchy h2 ON h1.mgr_id = h2.id;

SELECT pg_get_viewdef('v_hierarchy_row'::regclass);

DROP VIEW v_hierarchy_row;
DROP TABLE IF EXISTS hierarchy CASCADE;

