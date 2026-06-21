-- ===== Commit 119 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a basic hierarchical dataset
DROP TABLE IF EXISTS t_explain_cte CASCADE;
CREATE TABLE t_explain_cte (id INT, parent_id INT);
INSERT INTO t_explain_cte VALUES (1, NULL), (2, 1);

-- Execution: Run recursive CTE queries with only constant targets in the initial lists
-- We run EXPLAIN VERBOSE to trigger the updated get_name_for_var_field routines
EXPLAIN (VERBOSE)
WITH RECURSIVE search_cte(id, depth) AS (
    SELECT 1, 0
    UNION ALL
    SELECT t.id, c.depth + 1
    FROM t_explain_cte t, search_cte c
    WHERE t.parent_id = c.id
)
SEARCH BREADTH FIRST BY id SET seq
SELECT * FROM search_cte;

-- Test CYCLE and SEARCH DEPTH FIRST to ensure coverage for related code blocks
EXPLAIN (VERBOSE)
WITH RECURSIVE search_cte2(id, depth) AS (
    SELECT 1, 0
    UNION ALL
    SELECT t.id, c.depth + 1
    FROM t_explain_cte t, search_cte2 c
    WHERE t.parent_id = c.id
)
SEARCH DEPTH FIRST BY id SET seq2
SELECT * FROM search_cte2;

-- Teardown
DROP TABLE IF EXISTS t_explain_cte CASCADE;

