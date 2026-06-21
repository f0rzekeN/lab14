-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_insert_alias CASCADE;
CREATE TABLE test_insert_alias (id INT, val TEXT);

-- Execution
-- This triggers get_insert_query_def -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) INSERT INTO test_insert_alias AS t (id, val) VALUES (1, 'test');

-- Teardown
DROP TABLE IF EXISTS test_insert_alias CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_update_alias CASCADE;
CREATE TABLE test_update_alias (id INT, val TEXT);
INSERT INTO test_update_alias VALUES (1, 'old');

-- Execution
-- This triggers get_update_query_def -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) UPDATE test_update_alias AS t SET val = 'new' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_update_alias CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_delete_alias CASCADE;
CREATE TABLE test_delete_alias (id INT, val TEXT);
INSERT INTO test_delete_alias VALUES (1, 'test');

-- Execution
-- This triggers get_delete_query_def -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) DELETE FROM test_delete_alias AS t WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_delete_alias CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_select_alias CASCADE;
CREATE TABLE test_select_alias (id INT);
INSERT INTO test_select_alias VALUES (1);

-- Execution
-- This triggers get_from_clause_item -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) SELECT * FROM test_select_alias AS t;

-- Teardown
DROP TABLE IF EXISTS test_select_alias CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_cte_alias CASCADE;
CREATE TABLE test_cte_alias (id INT);
INSERT INTO test_cte_alias VALUES (1);

-- Execution
-- This triggers get_from_clause_item -> get_rte_alias for a CTE reference.
-- The CTE 't' acts as an RTE_CTE. The logic checks if refname differs from ctename.
EXPLAIN (VERBOSE, COSTS OFF) WITH t AS (SELECT * FROM test_cte_alias) SELECT * FROM t;

-- Teardown
DROP TABLE IF EXISTS test_cte_alias CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS suite_ruleutils_t1 CASCADE;
DROP TABLE IF EXISTS suite_ruleutils_t2 CASCADE;
CREATE TABLE suite_ruleutils_t1 (a int);
CREATE TABLE suite_ruleutils_t2 (b int);
CREATE VIEW suite_ruleutils_v AS SELECT * FROM suite_ruleutils_t1;
CREATE RULE suite_ruleutils_v_r AS
  ON INSERT TO suite_ruleutils_v
  DO INSTEAD WITH t AS (SELECT 1 AS c)
    INSERT INTO suite_ruleutils_t2 AS ins_alias
    SELECT t.c FROM t;

-- Execution: deparse the rule, triggering INSERT alias handling and colNamesVisible
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'suite_ruleutils_v_r';

-- Teardown
DROP RULE IF EXISTS suite_ruleutils_v_r ON suite_ruleutils_v CASCADE;
DROP VIEW IF EXISTS suite_ruleutils_v CASCADE;
DROP TABLE IF EXISTS suite_ruleutils_t1 CASCADE;
DROP TABLE IF EXISTS suite_ruleutils_t2 CASCADE;

-- --- Test Case 7 ---
-- Setup
DROP TABLE IF EXISTS suite_ruleutils_a CASCADE;
DROP TABLE IF EXISTS suite_ruleutils_b CASCADE;
CREATE TABLE suite_ruleutils_a (x int, y int);
CREATE TABLE suite_ruleutils_b (x int, y int);
INSERT INTO suite_ruleutils_a VALUES (1,1), (2,3);
INSERT INTO suite_ruleutils_b VALUES (2,2), (4,4);

CREATE VIEW suite_ruleutils_v2 AS
  SELECT * FROM suite_ruleutils_a WHERE (x, y) > (1, 2)
  UNION
  SELECT * FROM suite_ruleutils_b WHERE (x, y) < (3, 4);

-- Execution: deparse the view, exercising row-comparison list and setop paths
SELECT pg_get_viewdef('suite_ruleutils_v2');

-- Teardown
DROP VIEW IF EXISTS suite_ruleutils_v2 CASCADE;
DROP TABLE IF EXISTS suite_ruleutils_a CASCADE;
DROP TABLE IF EXISTS suite_ruleutils_b CASCADE;

-- --- Test Case 8 ---
DROP VIEW IF EXISTS ma_101_alias_view CASCADE;
DROP FUNCTION IF EXISTS ma_101_srf(int) CASCADE;
CREATE FUNCTION ma_101_srf(n int) RETURNS TABLE(x int)
LANGUAGE SQL
AS $$
  SELECT generate_series(1, n)
$$;
CREATE VIEW ma_101_alias_view AS
WITH ma_101_cte AS (
  SELECT 1 AS c
)
SELECT *
FROM ma_101_srf(2),
     (VALUES (1, 10), (2, 20)) AS ma_101_vals(a, b),
     (SELECT c FROM ma_101_cte) AS ma_101_subq;
SELECT pg_get_viewdef('ma_101_alias_view'::regclass, true);
DROP VIEW IF EXISTS ma_101_alias_view CASCADE;
DROP FUNCTION IF EXISTS ma_101_srf(int) CASCADE;

-- --- Test Case 9 ---
DROP VIEW IF EXISTS ma_101_dml_v CASCADE;
DROP TABLE IF EXISTS ma_101_dml_base CASCADE;
DROP TABLE IF EXISTS ma_101_dml_log CASCADE;
CREATE TABLE ma_101_dml_base (id int PRIMARY KEY, val int);
CREATE TABLE ma_101_dml_log (id int, val int);
CREATE VIEW ma_101_dml_v AS SELECT id, val FROM ma_101_dml_base;
CREATE RULE ma_101_insert_rule AS
  ON INSERT TO ma_101_dml_v
  DO INSTEAD
  INSERT INTO ma_101_dml_log AS ma_101_log_alias (id, val)
  SELECT NEW.id, NEW.val
  RETURNING ma_101_log_alias.id, ma_101_log_alias.val;
SELECT pg_get_ruledef(oid)
FROM pg_rewrite
WHERE rulename = 'ma_101_insert_rule';
DROP VIEW IF EXISTS ma_101_dml_v CASCADE;
DROP TABLE IF EXISTS ma_101_dml_base CASCADE;
DROP TABLE IF EXISTS ma_101_dml_log CASCADE;

-- --- Test Case 10 ---
DROP VIEW IF EXISTS ma_101_v2_rel CASCADE;
DROP VIEW IF EXISTS ma_101_v2_func CASCADE;
DROP VIEW IF EXISTS ma_101_v2_values CASCADE;
DROP VIEW IF EXISTS ma_101_v2_cte CASCADE;
DROP SCHEMA IF EXISTS ma_101_s1 CASCADE;
DROP SCHEMA IF EXISTS ma_101_s2 CASCADE;
CREATE SCHEMA ma_101_s1;
CREATE SCHEMA ma_101_s2;
CREATE TABLE ma_101_s1.same_name (id int);
CREATE TABLE ma_101_s2.same_name (id int);
CREATE VIEW ma_101_v2_rel AS
  SELECT *
  FROM ma_101_s1.same_name
  JOIN ma_101_s2.same_name USING (id);
CREATE VIEW ma_101_v2_func AS
  SELECT *
  FROM generate_series(1, 3);
CREATE VIEW ma_101_v2_values AS
  VALUES (1, 'a'), (2, 'b');
CREATE VIEW ma_101_v2_cte AS
  WITH same_name AS (SELECT 1 AS id)
  SELECT *
  FROM same_name
  JOIN ma_101_s1.same_name USING (id);
SELECT pg_get_viewdef('ma_101_v2_rel'::regclass, true);
SELECT pg_get_viewdef('ma_101_v2_func'::regclass, true);
SELECT pg_get_viewdef('ma_101_v2_values'::regclass, true);
SELECT pg_get_viewdef('ma_101_v2_cte'::regclass, true);
DROP VIEW IF EXISTS ma_101_v2_rel CASCADE;
DROP VIEW IF EXISTS ma_101_v2_func CASCADE;
DROP VIEW IF EXISTS ma_101_v2_values CASCADE;
DROP VIEW IF EXISTS ma_101_v2_cte CASCADE;
DROP SCHEMA IF EXISTS ma_101_s1 CASCADE;
DROP SCHEMA IF EXISTS ma_101_s2 CASCADE;

-- --- Test Case 11 ---
DROP VIEW IF EXISTS ma_101_v3_func CASCADE;
CREATE VIEW ma_101_v3_func AS
  SELECT 1 AS marker
  FROM generate_series(1, 3);
SELECT pg_get_viewdef('ma_101_v3_func'::regclass, true);
DROP VIEW IF EXISTS ma_101_v3_func CASCADE;

-- --- Test Case 12 ---
DROP VIEW IF EXISTS ma_101_v3_values CASCADE;
CREATE VIEW ma_101_v3_values AS
  SELECT 1 AS marker
  FROM (VALUES (1), (2));
SELECT pg_get_viewdef('ma_101_v3_values'::regclass, true);
DROP VIEW IF EXISTS ma_101_v3_values CASCADE;

-- --- Test Case 13 ---
DROP VIEW IF EXISTS ma_101_v3_cte CASCADE;
CREATE VIEW ma_101_v3_cte AS
WITH ma_101_dup AS (
  SELECT 1 AS id
)
SELECT 1 AS marker
FROM ma_101_dup
WHERE EXISTS (
  WITH ma_101_dup AS (
    SELECT 2 AS id
  )
  SELECT 1
  FROM ma_101_dup
);
SELECT pg_get_viewdef('ma_101_v3_cte'::regclass, true);
DROP VIEW IF EXISTS ma_101_v3_cte CASCADE;

-- --- Test Case 14 ---
DROP VIEW IF EXISTS ma_101_v5_func_view CASCADE;
DROP FUNCTION IF EXISTS ma_101_v5_pairs() CASCADE;
DROP TYPE IF EXISTS ma_101_v5_pair CASCADE;
CREATE TYPE ma_101_v5_pair AS (a int, b int);
CREATE FUNCTION ma_101_v5_pairs() RETURNS SETOF ma_101_v5_pair
LANGUAGE SQL
AS $$
  SELECT v.a, v.b
  FROM (VALUES (1, 10), (2, 20)) AS v(a, b)
$$;
CREATE VIEW ma_101_v5_func_view AS
  SELECT *
  FROM ma_101_v5_pairs();
SELECT pg_get_viewdef('ma_101_v5_func_view'::regclass, true);
DROP VIEW IF EXISTS ma_101_v5_func_view CASCADE;
DROP FUNCTION IF EXISTS ma_101_v5_pairs() CASCADE;
DROP TYPE IF EXISTS ma_101_v5_pair CASCADE;

-- --- Test Case 15 ---
DROP VIEW IF EXISTS ma_101_v5_values_view CASCADE;
CREATE VIEW ma_101_v5_values_view(x, y) AS
  VALUES (1, 'alpha'), (2, 'beta');
SELECT pg_get_viewdef('ma_101_v5_values_view'::regclass, true);
DROP VIEW IF EXISTS ma_101_v5_values_view CASCADE;

-- --- Test Case 16 ---
DROP VIEW IF EXISTS ma_101_func_rte_no_alias_v1 CASCADE;
DROP FUNCTION IF EXISTS ma_101_int_series_v1(int) CASCADE;
CREATE FUNCTION ma_101_int_series_v1(n int) RETURNS SETOF int
LANGUAGE SQL
STABLE
AS $$ SELECT generate_series(1, n) $$;
CREATE VIEW ma_101_func_rte_no_alias_v1 AS
  SELECT ma_101_int_series_v1
  FROM ma_101_int_series_v1(3);
SELECT pg_get_viewdef('ma_101_func_rte_no_alias_v1'::regclass, true);
DROP VIEW IF EXISTS ma_101_func_rte_no_alias_v1 CASCADE;
DROP FUNCTION IF EXISTS ma_101_int_series_v1(int) CASCADE;

