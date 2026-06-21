-- ===== Commit 119 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a'), (3, 1, 'b'),
    (4, 2, 'c'), (5, 3, 'd'), (6, 4, 'e');

-- Recursive CTE with constant initial value (the planner folds RowExpr into Const)
-- EXPLAIN VERBOSE triggers get_name_for_var_field on the recursive reference
EXPLAIN VERBOSE
WITH RECURSIVE tree(id, depth) AS (
    SELECT 1, 0
    UNION ALL
    SELECT g.id, t.depth + 1
    FROM graph_nodes g JOIN tree t ON g.parent = t.id
)
SELECT * FROM tree;

-- Same pattern with explicit RowExpr
EXPLAIN VERBOSE
WITH RECURSIVE walk AS (
    SELECT 1 AS node_id, ARRAY[1] AS path
    UNION ALL
    SELECT g.id, w.path || g.id
    FROM graph_nodes g JOIN walk w ON g.parent = w.node_id
    WHERE NOT g.id = ANY(w.path)
)
SELECT * FROM walk;

-- Teardown
DROP TABLE IF EXISTS graph_nodes CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS hierarchy CASCADE;
CREATE TABLE hierarchy(id int PRIMARY KEY, mgr_id int, name text);
INSERT INTO hierarchy VALUES (1, NULL, 'CEO'), (2, 1, 'VP1'), (3, 1, 'VP2'),
    (4, 2, 'M1'), (5, 2, 'M2'), (6, 3, 'M3');

-- Recursive CTE starting with all constants
EXPLAIN VERBOSE
WITH RECURSIVE org AS (
    SELECT 1 AS emp_id, 'CEO'::text AS title, 0 AS level
    UNION ALL
    SELECT h.id, h.name, o.level + 1
    FROM hierarchy h JOIN org o ON h.mgr_id = o.emp_id
)
SELECT * FROM org ORDER BY level, emp_id;

-- Recursive CTE with EXPLAIN VERBOSE and complex expressions
EXPLAIN VERBOSE
WITH RECURSIVE tree AS (
    SELECT 1 AS node, '{1}'::int[] AS ancestors, 0 AS depth
    UNION ALL
    SELECT h.id, t.ancestors || h.id, t.depth + 1
    FROM hierarchy h JOIN tree t ON h.mgr_id = t.node
    WHERE NOT h.id = ANY(t.ancestors)
)
SELECT * FROM tree ORDER BY depth;

-- Recursive CTE with constant RowExpr that gets folded
EXPLAIN VERBOSE
WITH RECURSIVE walk(start_id, current_id, steps) AS (
    SELECT 1, 1, 0
    UNION ALL
    SELECT w.start_id, h.id, w.steps + 1
    FROM hierarchy h JOIN walk w ON h.mgr_id = w.current_id
    WHERE w.steps < 10
)
SELECT * FROM walk ORDER BY steps;

-- Teardown
DROP TABLE IF EXISTS hierarchy CASCADE;

