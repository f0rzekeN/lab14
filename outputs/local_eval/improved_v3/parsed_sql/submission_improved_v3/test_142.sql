-- ===== Commit 142 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS subq_base CASCADE;
DROP VIEW IF EXISTS joint_view_142 CASCADE;
DROP VIEW IF EXISTS val_view_142 CASCADE;

-- Setup: View with subquery in FROM clause triggers RTE_SUBQUERY path
CREATE TABLE subq_base (id INT);
INSERT INTO subq_base VALUES (1);

CREATE VIEW joint_view_142 AS
  SELECT * FROM
    (SELECT 1 AS id) AS sq,
    (VALUES (2)) AS v(val);

-- Execution: pg_get_viewdef triggers get_from_clause_item -> RTE_SUBQUERY alias
SELECT pg_get_viewdef('joint_view_142'::regclass);

DROP VIEW joint_view_142;
DROP TABLE subq_base CASCADE;

