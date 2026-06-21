-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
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

-- --- Test Case 2 ---
-- View with no explicit alias on the function
CREATE VIEW vw_func_no_alias AS SELECT * FROM generate_series(5, 7);
SELECT pg_get_viewdef('vw_func_no_alias'::regclass);

-- Cleanup
DROP VIEW vw_func_no_alias CASCADE;

-- --- Test Case 3 ---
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

-- --- Test Case 4 ---
-- CREATE RULE test setup
CREATE TABLE tb_dml_src (id INT, val INT);
CREATE TABLE tb_dml_tgt (id INT, val INT);

-- INSERT rule with alias
CREATE RULE rule_ins_alias AS ON INSERT TO tb_dml_src DO INSTEAD
  INSERT INTO tb_dml_tgt AS my_tgt VALUES (NEW.id, NEW.val);
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_ins_alias';

-- UPDATE rule
CREATE RULE rule_upd_alias AS ON UPDATE TO tb_dml_src DO INSTEAD
  UPDATE tb_dml_tgt AS my_tgt SET val = NEW.val WHERE id = OLD.id;
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_upd_alias';

-- DELETE rule
CREATE RULE rule_del_alias AS ON DELETE TO tb_dml_src DO INSTEAD
  DELETE FROM tb_dml_tgt AS my_tgt WHERE id = OLD.id;
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_del_alias';

-- Test the rules
INSERT INTO tb_dml_src VALUES (1, 10);
UPDATE tb_dml_src SET val = 20 WHERE id = 1;
DELETE FROM tb_dml_src WHERE id = 1;

-- Cleanup
DROP TABLE tb_dml_src CASCADE;
DROP TABLE tb_dml_tgt CASCADE;

-- --- Test Case 5 ---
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

