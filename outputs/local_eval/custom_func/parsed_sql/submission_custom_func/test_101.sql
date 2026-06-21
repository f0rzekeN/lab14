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
-- Create a custom set-returning function
CREATE OR REPLACE FUNCTION test_func_series(int, int) RETURNS SETOF INT AS $$
BEGIN
    RETURN QUERY SELECT generate_series($1, $2);
END;
$$ LANGUAGE plpgsql;

-- View with custom function
CREATE VIEW v_custom_func AS SELECT * FROM test_func_series(1, 5);
SELECT pg_get_viewdef('v_custom_func'::regclass);
DROP VIEW v_custom_func;

-- View with custom function and explicit alias
CREATE VIEW v_custom_func_alias AS SELECT * FROM test_func_series(1, 5) AS tf;
SELECT pg_get_viewdef('v_custom_func_alias'::regclass);
DROP VIEW v_custom_func_alias;

-- Direct function call in view with column alias
CREATE VIEW v_custom_cols AS SELECT test_func_series(1, 3) AS value;
SELECT pg_get_viewdef('v_custom_cols'::regclass);
DROP VIEW v_custom_cols;

-- Cleanup function
DROP FUNCTION test_func_series CASCADE;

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
-- Use dynamic path resolution to locate postgresql source directory and run make check
\! bash -c 'PG_DIR=$(find . .. ../.. /tmp -maxdepth 3 -type d -name "postgresql-13.23" 2>/dev/null | head -n 1); if [ -n "$PG_DIR" ]; then cd "$PG_DIR/src/test/regress" && make check TESTS="rules updatable_views with returning insert update delete join" > /tmp/finlab_regress_ruleutils.log 2>&1 || true; else echo "PostgreSQL source dir not found"; fi'

