-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE TABLE rule_test1 (id INT);
CREATE RULE rule_ins AS ON INSERT TO rule_test1 DO INSTEAD
  INSERT INTO rule_test1 AS t2 VALUES (NEW.id);

-- Execution: Use OID from pg_rewrite (not regclass) to call pg_get_ruledef
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_ins';

-- Teardown

-- --- Test Case 2 ---
-- Setup: Two schemas with same table name to trigger RTE_RELATION alias != relation name
CREATE SCHEMA sch1;
CREATE SCHEMA sch2;
CREATE TABLE sch1.conflict_t (id INT);
INSERT INTO sch1.conflict_t VALUES (1);
CREATE TABLE sch2.conflict_t (id INT);
INSERT INTO sch2.conflict_t VALUES (2);

-- View without explicit aliases but both from different schemas with same name
-- This triggers set_rtable_names name resolution, forcing alias != relation name
CREATE VIEW v_noalias AS SELECT sch1.conflict_t.id, sch2.conflict_t.id AS id2 FROM sch1.conflict_t, sch2.conflict_t;
SELECT pg_get_viewdef('v_noalias'::regclass);

-- View with same-name CTE and table (CTE name wins, table gets suffix)
CREATE TABLE mycte (id INT, val INT);
INSERT INTO mycte VALUES (1, 10);
CREATE VIEW v_cte_noalias AS WITH mycte AS (SELECT 2 AS id, 20 AS val) SELECT mycte.id, mycte_1.id AS tbl_id FROM mycte, mycte AS mycte_1 WHERE mycte.id = mycte_1.val;
SELECT pg_get_viewdef('v_cte_noalias'::regclass);

-- View with self-join and column conflict disambiguation (triggers colinfo->printaliases)
CREATE TABLE self_disamb (id INT, name TEXT);
INSERT INTO self_disamb VALUES (1, 'a');
CREATE VIEW v_self_disamb AS SELECT self_disamb.id, self_disamb_1.id AS id2 FROM self_disamb, self_disamb self_disamb_1;
SELECT pg_get_viewdef('v_self_disamb'::regclass);

-- Teardown

-- --- Test Case 3 ---
-- View with function RTE that has no explicit alias in the view definition
-- The deparser will hit the RTE_FUNCTION branch with rte->alias == NULL
CREATE VIEW v_func_t AS SELECT * FROM generate_series(1, 3);
SELECT pg_get_viewdef('v_func_t'::regclass);

-- --- Test Case 4 ---
CREATE VIEW v21_101_cte_alias AS
SELECT *
FROM (
  WITH nested_cte AS (SELECT 1 AS id)
  SELECT * FROM nested_cte
) AS nested_cte;
SELECT pg_get_viewdef('v21_101_cte_alias'::regclass);

-- --- Test Case 5 ---
\! bash -lc 'cd /home/ijiu956/Fin_Lab/postgresql-13.23/src/test/regress && make check TESTS="rules updatable_views with returning insert update delete join" >/tmp/finlab_regress_ruleutils.log 2>&1 || true'

