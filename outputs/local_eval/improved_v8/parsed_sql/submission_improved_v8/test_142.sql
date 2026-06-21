-- ===== Commit 142 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: View with subquery in FROM clause triggers RTE_SUBQUERY path
DROP TABLE IF EXISTS subq_base CASCADE;
DROP VIEW IF EXISTS subq_view CASCADE;
CREATE TABLE subq_base (id INT);
INSERT INTO subq_base VALUES (1);

CREATE VIEW subq_view AS
SELECT * FROM (SELECT id FROM subq_base) AS sq;

-- Execution: pg_get_viewdef triggers get_from_clause_item -> RTE_SUBQUERY alias
SELECT pg_get_viewdef('subq_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS subq_view CASCADE;
DROP TABLE IF EXISTS subq_base CASCADE;

-- --- Test Case 2 ---
-- Setup: View with VALUES in FROM clause triggers RTE_VALUES path
DROP VIEW IF EXISTS val_view CASCADE;
CREATE VIEW val_view AS
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS v(c1, c2);

-- Execution: pg_get_viewdef triggers get_from_clause_item -> RTE_VALUES alias
SELECT pg_get_viewdef('val_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS val_view CASCADE;

