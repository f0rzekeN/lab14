-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Environment initialization
CREATE TABLE tb_rule_tgt (val INT);
CREATE RULE rule_insert_alias AS ON INSERT TO tb_rule_tgt DO INSTEAD
  INSERT INTO tb_rule_tgt AS my_tgt VALUES (NEW.val);

-- Execution: Trigger get_rte_alias by calling pg_get_ruledef with OID
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_insert_alias';

-- Cleanup
DROP TABLE tb_rule_tgt CASCADE;

-- --- Test Case 2 ---
-- Schema collision setup
CREATE SCHEMA schema_a;
CREATE SCHEMA schema_b;
CREATE TABLE schema_a.conflicting_tab (val INT);
INSERT INTO schema_a.conflicting_tab VALUES (11);
CREATE TABLE schema_b.conflicting_tab (val INT);
INSERT INTO schema_b.conflicting_tab VALUES (22);

-- Create view to trigger set_rtable_names resolution
CREATE VIEW vw_schema_conflict AS SELECT schema_a.conflicting_tab.val, schema_b.conflicting_tab.val AS v2 FROM schema_a.conflicting_tab, schema_b.conflicting_tab;
SELECT pg_get_viewdef('vw_schema_conflict'::regclass);

-- CTE vs table name shadowing
CREATE TABLE tbl_shadowed (val INT, k INT);
INSERT INTO tbl_shadowed VALUES (10, 100);
CREATE VIEW vw_cte_shadow AS WITH tbl_shadowed AS (SELECT 20 AS val, 200 AS k) SELECT tbl_shadowed.val, t2.val AS v2 FROM tbl_shadowed, tbl_shadowed AS t2 WHERE tbl_shadowed.val = t2.k;
SELECT pg_get_viewdef('vw_cte_shadow'::regclass);

-- Self-join triggering printaliases
CREATE TABLE tb_self (val INT);
INSERT INTO tb_self VALUES (1);
CREATE VIEW vw_self_join AS SELECT tb_self.val, t2.val AS v2 FROM tb_self, tb_self t2;
SELECT pg_get_viewdef('vw_self_join'::regclass);

-- Cleanup
DROP VIEW vw_schema_conflict CASCADE;
DROP VIEW vw_cte_shadow CASCADE;
DROP VIEW vw_self_join CASCADE;
DROP TABLE tbl_shadowed CASCADE;
DROP TABLE tb_self CASCADE;
DROP SCHEMA schema_a CASCADE;
DROP SCHEMA schema_b CASCADE;

-- --- Test Case 3 ---
-- View with no explicit alias on the function
CREATE VIEW vw_func_no_alias AS SELECT * FROM generate_series(5, 7);
SELECT pg_get_viewdef('vw_func_no_alias'::regclass);

-- Cleanup
DROP VIEW vw_func_no_alias CASCADE;

-- --- Test Case 4 ---
-- Nested CTE conflict
CREATE VIEW vw_nested_cte_conflict AS
SELECT *
FROM (
  WITH inner_cte AS (SELECT 99 AS val)
  SELECT * FROM inner_cte
) AS inner_cte;
SELECT pg_get_viewdef('vw_nested_cte_conflict'::regclass);

-- Cleanup
DROP VIEW vw_nested_cte_conflict CASCADE;

-- --- Test Case 5 ---
-- Test CTE with multiple references to trigger deparsing
CREATE TABLE cte_test_base (id INT, val TEXT);
INSERT INTO cte_test_base VALUES (1, 'a'), (2, 'b');

CREATE VIEW vw_cte_multi_ref AS
WITH cte1 AS (SELECT * FROM cte_test_base),
     cte2 AS (SELECT c1.id FROM cte1 c1 JOIN cte1 c2 ON c1.id = c2.id)
SELECT * FROM cte2;

SELECT pg_get_viewdef('vw_cte_multi_ref'::regclass);

-- Test recursive CTE deparsing
CREATE VIEW vw_recursive AS
WITH RECURSIVE rec(id, path) AS (
    SELECT id, ARRAY[id] FROM cte_test_base WHERE id = 1
    UNION ALL
    SELECT b.id, r.path || b.id
    FROM cte_test_base b
    JOIN rec r ON b.id = r.path[array_length(r.path, 1)]
)
SELECT * FROM rec;

SELECT pg_get_viewdef('vw_recursive'::regclass);

-- Cleanup
DROP VIEW vw_cte_multi_ref CASCADE;
DROP VIEW vw_recursive CASCADE;
DROP TABLE cte_test_base CASCADE;

-- --- Test Case 6 ---
-- Using TWO OUT parameters makes the function return a true composite RECORD type.
-- This pins the "real" column names to val1 and val2. When the function is renamed,
-- the column names do not change, which gracefully bypasses the colinfo->printaliases = true
-- trap set by set_relation_column_names, allowing the code to reach line 10547!
CREATE FUNCTION my_rename_func_10547(OUT val1 int, OUT val2 int) AS 'SELECT 1, 2' LANGUAGE sql;
CREATE VIEW vw_rename_10547 AS SELECT * FROM my_rename_func_10547();

-- Rename the function. The column names val1, val2 remain completely unaffected.
ALTER FUNCTION my_rename_func_10547() RENAME TO my_rename_func_10547_new;

-- Deparse: reaches RTE_FUNCTION branch, sees alias mismatch, and correctly sets printalias = true
SELECT pg_get_viewdef('vw_rename_10547'::regclass);

-- Cleanup
DROP VIEW vw_rename_10547 CASCADE;
DROP FUNCTION my_rename_func_10547_new CASCADE;

