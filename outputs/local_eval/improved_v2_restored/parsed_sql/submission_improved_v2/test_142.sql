-- ===== Commit 142 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE VIEW joint_view_142 AS
  SELECT * FROM
    (SELECT 1 AS id) AS sq,
    (VALUES (2)) AS v(val);

SELECT pg_get_viewdef('joint_view_142'::regclass);

DROP VIEW joint_view_142;

