-- ===== Commit 142 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===: View with subquery in FROM clause triggers RTE_SUBQUERY path
CREATE TABLE subq_base (id INT);
INSERT INTO subq_base VALUES (1);

CREATE VIEW subq_view AS
SELECT * FROM (SELECT id FROM subq_base) AS sq;

-- === Main Test ===: pg_get_viewdef triggers get_from_clause_item -> RTE_SUBQUERY alias
SELECT pg_get_viewdef('subq_view'::regclass);

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===: View with VALUES in FROM clause triggers RTE_VALUES path
CREATE VIEW val_view AS
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS v(c1, c2);

-- === Main Test ===: pg_get_viewdef triggers get_from_clause_item -> RTE_VALUES alias
SELECT pg_get_viewdef('val_view'::regclass);

-- === Cleanup ===

