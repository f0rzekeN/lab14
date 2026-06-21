-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: CTE + INSERT with alias triggers get_rte_alias for resultRelation
WITH t AS (SELECT * FROM test_t1) INSERT INTO test_t1 AS t2 SELECT * FROM t;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution
WITH t AS (SELECT * FROM test_t1) UPDATE test_t1 SET id = 2 FROM t WHERE test_t1.id = t.id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution
WITH t AS (SELECT * FROM test_t1) DELETE FROM test_t1 USING t WHERE test_t1.id = t.id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution
WITH t AS (SELECT * FROM test_t1) INSERT INTO test_t1 (id) SELECT id FROM t;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: CTE name "test_t1" conflicts with table name, triggers alias printing in RTE_CTE path
WITH test_t1 AS (SELECT * FROM test_t1 AS t) UPDATE test_t1 SET id = 2 FROM test_t1 AS cte WHERE test_t1.id = cte.id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS rule_test1 CASCADE;
CREATE TABLE rule_test1 (id INT);
CREATE RULE rule_ins AS ON INSERT TO rule_test1 DO INSTEAD
  INSERT INTO rule_test1 AS t2 VALUES (NEW.id);

-- Execution: Use OID from pg_rewrite (not regclass) to call pg_get_ruledef
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_ins';

-- Teardown
DROP TABLE IF EXISTS rule_test1 CASCADE;

-- --- Test Case 7 ---
-- Setup
DROP TABLE IF EXISTS func_test CASCADE;
DROP VIEW IF EXISTS func_view CASCADE;
CREATE TABLE func_test (id INT);
INSERT INTO func_test VALUES (1);

CREATE VIEW func_view AS
SELECT * FROM func_test, generate_series(1,5) AS gsn;

-- Execution: pg_get_viewdef triggers ruleutils deparsing with RTE_FUNCTION
SELECT pg_get_viewdef('func_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS func_view CASCADE;
DROP TABLE IF EXISTS func_test CASCADE;

-- --- Test Case 8 ---
-- Setup
DROP TABLE IF EXISTS subq_test CASCADE;
DROP VIEW IF EXISTS subq_view CASCADE;
CREATE TABLE subq_test (id INT);
INSERT INTO subq_test VALUES (1);

CREATE VIEW subq_view AS
SELECT * FROM (SELECT id FROM subq_test) AS sq;

-- Execution: pg_get_viewdef triggers deparsing of RTE_SUBQUERY alias
SELECT pg_get_viewdef('subq_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS subq_view CASCADE;
DROP TABLE IF EXISTS subq_test CASCADE;

-- --- Test Case 9 ---
-- Setup
DROP VIEW IF EXISTS val_view CASCADE;

CREATE VIEW val_view AS
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS v(col1, col2);

-- Execution: pg_get_viewdef triggers deparsing of RTE_VALUES alias
SELECT pg_get_viewdef('val_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS val_view CASCADE;

-- --- Test Case 10 ---
-- Setup
DROP TABLE IF EXISTS cte_test CASCADE;
DROP VIEW IF EXISTS cte_view CASCADE;
CREATE TABLE cte_test (id INT);
INSERT INTO cte_test VALUES (1);

CREATE VIEW cte_view AS
WITH cte_test AS (SELECT id FROM cte_test AS x) SELECT * FROM cte_test;

-- Execution: pg_get_viewdef triggers deparsing of CTE with name conflict
SELECT pg_get_viewdef('cte_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS cte_view CASCADE;
DROP TABLE IF EXISTS cte_test CASCADE;

-- --- Test Case 11 ---
-- Setup: Create views containing various RTE types with aliases
DROP VIEW IF EXISTS v_func CASCADE;
CREATE VIEW v_func AS SELECT * FROM generate_series(1,5) AS g(val);
SELECT pg_get_viewdef('v_func'::regclass);

DROP VIEW IF EXISTS v_subq CASCADE;
CREATE VIEW v_subq AS SELECT * FROM (SELECT 1 AS a) AS sub;
SELECT pg_get_viewdef('v_subq'::regclass);

DROP VIEW IF EXISTS v_vals CASCADE;
CREATE VIEW v_vals AS SELECT * FROM (VALUES (1,2), (3,4)) AS v(a, b);
SELECT pg_get_viewdef('v_vals'::regclass);

DROP VIEW IF EXISTS v_cte CASCADE;
CREATE VIEW v_cte AS WITH cte AS (SELECT 1 AS x) SELECT * FROM cte AS different_name;
SELECT pg_get_viewdef('v_cte'::regclass);

DROP VIEW IF EXISTS v_rel_alias CASCADE;
CREATE TABLE rel_alias_tbl (id INT);
INSERT INTO rel_alias_tbl VALUES (1);
CREATE VIEW v_rel_alias AS SELECT * FROM rel_alias_tbl AS different_name;
SELECT pg_get_viewdef('v_rel_alias'::regclass);

DROP VIEW IF EXISTS v_selfjoin CASCADE;
CREATE TABLE selfjoin_tbl (id INT, val INT);
INSERT INTO selfjoin_tbl VALUES (1, 10), (2, 20);
CREATE VIEW v_selfjoin AS SELECT a.id, b.val FROM selfjoin_tbl a, selfjoin_tbl b WHERE a.id = b.id;
SELECT pg_get_viewdef('v_selfjoin'::regclass);

-- Teardown
DROP VIEW IF EXISTS v_func CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_cte CASCADE;
DROP VIEW IF EXISTS v_rel_alias CASCADE;
DROP VIEW IF EXISTS v_selfjoin CASCADE;
DROP TABLE IF EXISTS rel_alias_tbl CASCADE;
DROP TABLE IF EXISTS selfjoin_tbl CASCADE;

-- --- Test Case 12 ---
-- Setup: Two schemas with same table name to trigger RTE_RELATION alias != relation name
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
CREATE SCHEMA sch1;
CREATE SCHEMA sch2;
CREATE TABLE sch1.conflict_t (id INT);
INSERT INTO sch1.conflict_t VALUES (1);
CREATE TABLE sch2.conflict_t (id INT);
INSERT INTO sch2.conflict_t VALUES (2);

-- View without explicit aliases but both from different schemas with same name
-- This triggers set_rtable_names name resolution, forcing alias != relation name
DROP VIEW IF EXISTS v_noalias CASCADE;
CREATE VIEW v_noalias AS SELECT sch1.conflict_t.id, sch2.conflict_t.id AS id2 FROM sch1.conflict_t, sch2.conflict_t;
SELECT pg_get_viewdef('v_noalias'::regclass);

-- View with same-name CTE and table (CTE name wins, table gets suffix)
DROP TABLE IF EXISTS mycte CASCADE;
CREATE TABLE mycte (id INT, val INT);
INSERT INTO mycte VALUES (1, 10);
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
CREATE VIEW v_cte_noalias AS WITH mycte AS (SELECT 2 AS id, 20 AS val) SELECT mycte.id, mycte_1.id AS tbl_id FROM mycte, mycte AS mycte_1 WHERE mycte.id = mycte_1.val;
SELECT pg_get_viewdef('v_cte_noalias'::regclass);

-- View with self-join and column conflict disambiguation (triggers colinfo->printaliases)
DROP TABLE IF EXISTS self_disamb CASCADE;
CREATE TABLE self_disamb (id INT, name TEXT);
INSERT INTO self_disamb VALUES (1, 'a');
DROP VIEW IF EXISTS v_self_disamb CASCADE;
CREATE VIEW v_self_disamb AS SELECT self_disamb.id, self_disamb_1.id AS id2 FROM self_disamb, self_disamb self_disamb_1;
SELECT pg_get_viewdef('v_self_disamb'::regclass);

-- Teardown
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
DROP TABLE IF EXISTS mycte CASCADE;
DROP TABLE IF EXISTS self_disamb CASCADE;

-- --- Test Case 13 ---
-- View with function RTE that has no explicit alias in the view definition
-- The deparser will hit the RTE_FUNCTION branch with rte->alias == NULL
DROP VIEW IF EXISTS v_func_t CASCADE;
CREATE VIEW v_func_t AS SELECT * FROM generate_series(1, 3);
SELECT pg_get_viewdef('v_func_t'::regclass);
DROP VIEW IF EXISTS v_func_t CASCADE;

-- --- Test Case 14 ---
-- LATERAL with set-returning function creates RTE_FUNCTION entries
DROP TABLE IF EXISTS lat_t CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
CREATE TABLE lat_t (x INT);
INSERT INTO lat_t VALUES (1), (2);
CREATE VIEW v_lat AS
  SELECT * FROM lat_t,
  LATERAL (SELECT generate_series(1, lat_t.x)) AS lat(val);
SELECT pg_get_viewdef('v_lat'::regclass);
DROP VIEW IF EXISTS v_lat CASCADE;
DROP TABLE IF EXISTS lat_t CASCADE;

-- --- Test Case 15 ---
DROP VIEW IF EXISTS v21_101_cte_alias CASCADE;
CREATE VIEW v21_101_cte_alias AS
SELECT *
FROM (
  WITH nested_cte AS (SELECT 1 AS id)
  SELECT * FROM nested_cte
) AS nested_cte;
SELECT pg_get_viewdef('v21_101_cte_alias'::regclass);
DROP VIEW IF EXISTS v21_101_cte_alias CASCADE;

-- --- Test Case 16 ---
-- Setup: create views with function RTEs that force alias printing
DROP VIEW IF EXISTS v_func_alias1 CASCADE;
DROP VIEW IF EXISTS v_func_alias2 CASCADE;
DROP VIEW IF EXISTS v_subq_alias CASCADE;
DROP VIEW IF EXISTS v_values_alias CASCADE;
DROP FUNCTION IF EXISTS custom_gen();

-- Function RTE with renamed alias (forces printalias=true)
CREATE FUNCTION custom_gen() RETURNS SETOF int AS $$ SELECT g FROM generate_series(1,5) g $$ LANGUAGE SQL;

-- View with function RTE having different alias
CREATE VIEW v_func_alias1 AS SELECT * FROM custom_gen() AS cg;
CREATE VIEW v_func_alias2 AS SELECT cg FROM custom_gen() AS cg;

-- Subquery RTE (forces printalias=true at line 10553)
CREATE VIEW v_subq_alias AS SELECT x FROM (SELECT g AS x FROM generate_series(1,5) g) AS sub;

-- VALUES RTE (forces printalias=true at line 10553)
CREATE VIEW v_values_alias AS SELECT a, b FROM (VALUES (1,'x'),(2,'y')) AS v(a,b);

-- Call pg_get_viewdef to trigger ruleutils deparsing with alias printing
SELECT pg_get_viewdef('v_func_alias1'::regclass, true);
SELECT pg_get_viewdef('v_func_alias2'::regclass, true);
SELECT pg_get_viewdef('v_subq_alias'::regclass, true);
SELECT pg_get_viewdef('v_values_alias'::regclass, true);

-- Also test with pg_get_ruledef on DML rules involving function RTEs
DROP TABLE IF EXISTS t_rule_func CASCADE;
CREATE TABLE t_rule_func (id int, val text);
CREATE RULE r_func AS ON INSERT TO t_rule_func DO ALSO
    INSERT INTO t_rule_func SELECT * FROM (SELECT 99, 'from_func') AS sub(id, val);

-- Teardown
DROP RULE r_func ON t_rule_func;
DROP TABLE IF EXISTS t_rule_func CASCADE;
DROP VIEW IF EXISTS v_func_alias1 CASCADE;
DROP VIEW IF EXISTS v_func_alias2 CASCADE;
DROP VIEW IF EXISTS v_subq_alias CASCADE;
DROP VIEW IF EXISTS v_values_alias CASCADE;
DROP FUNCTION IF EXISTS custom_gen();

-- --- Test Case 17 ---
-- ruleutils get_rte_alias: exercise the else-if chain so RELATION-conflict,
-- FUNCTION, SUBQUERY/VALUES and CTE condition lines all execute during deparse
CREATE SCHEMA b101a; CREATE SCHEMA b101b;
CREATE TABLE b101a.t(id int); CREATE TABLE b101b.t(id int);
CREATE VIEW b101_rel AS SELECT b101a.t.id FROM b101a.t, b101b.t;
SELECT pg_get_viewdef('b101_rel'::regclass, true);
CREATE VIEW b101_fn AS SELECT generate_series FROM generate_series(1,3);
SELECT pg_get_viewdef('b101_fn'::regclass, true);
CREATE VIEW b101_cte AS WITH cte1 AS (SELECT 1 AS n) SELECT cte1.n FROM cte1;
SELECT pg_get_viewdef('b101_cte'::regclass, true);
CREATE VIEW b101_set AS SELECT 1 AS n UNION ALL SELECT 2;
SELECT pg_get_viewdef('b101_set'::regclass, true);
-- 10563: CTE rte with NULL alias but conflict-renamed (subquery alias == inner CTE name)
CREATE VIEW b101_cteconf AS SELECT * FROM (WITH nested AS (SELECT 1 AS id) SELECT * FROM nested) AS nested;
SELECT pg_get_viewdef('b101_cteconf'::regclass, true);
CREATE TABLE b101ct(id int);
CREATE VIEW b101_cteconf2 AS WITH b101ct AS (SELECT id FROM b101ct AS x) SELECT * FROM b101ct;
SELECT pg_get_viewdef('b101_cteconf2'::regclass, true);
DROP VIEW b101_rel, b101_fn, b101_cte, b101_set, b101_cteconf, b101_cteconf2; DROP TABLE b101ct;
DROP SCHEMA b101a CASCADE; DROP SCHEMA b101b CASCADE;

