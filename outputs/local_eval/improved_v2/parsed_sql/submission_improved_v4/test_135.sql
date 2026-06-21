-- ===== Commit 135 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP VIEW IF EXISTS test_v1 CASCADE;
CREATE TABLE test_t1 (id INT, val TEXT);
INSERT INTO test_t1 VALUES (1, 'a');

-- Create a view with an unnamed expression (defaults to ?column?)
CREATE VIEW test_v1 AS SELECT id + 1 FROM test_t1;

-- Execution: pg_get_viewdef calls get_query_def with colNamesVisible=true
SELECT pg_get_viewdef('test_v1'::regclass);

-- Teardown
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP FUNCTION IF EXISTS test_func1() CASCADE;
CREATE TABLE test_t2 (id INT);
INSERT INTO test_t2 VALUES (1);

-- Create a function with an unnamed expression in the body
CREATE OR REPLACE FUNCTION test_func1() RETURNS SETOF INT AS $$
    SELECT id + 1 FROM test_t2;
$$ LANGUAGE SQL;

-- Execution: pg_get_functiondef calls get_query_def with colNamesVisible=false
SELECT pg_get_functiondef('test_func1()'::regproc);

-- Teardown
DROP FUNCTION IF EXISTS test_func1() CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);
INSERT INTO test_t3 VALUES (1);

-- Execution: The EXISTS subquery calls get_query_def with colNamesVisible=false
-- The unnamed column in the subquery should not force an AS "?column?" label
SELECT EXISTS (SELECT id + 1 FROM test_t3 WHERE id = 1);

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT, val TEXT);

-- Execution: INSERT with RETURNING an unnamed expression
-- The RETURNING list is processed by get_target_list with colNamesVisible passed from get_insert_query_def
INSERT INTO test_t4 (id, val) VALUES (1, 'a') RETURNING id + 1;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT);
INSERT INTO test_t5 VALUES (1);

-- Execution: Subquery in FROM clause calls get_query_def with colNamesVisible=true
-- The unnamed column in the subquery should be explicitly labeled if it matters for the outer query
SELECT * FROM (SELECT id + 1 FROM test_t5) AS subq;

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

-- --- Test Case 6 ---
DROP VIEW IF EXISTS ma_135_update_v CASCADE;
DROP TABLE IF EXISTS ma_135_update_base CASCADE;
CREATE TABLE ma_135_update_base (id int PRIMARY KEY, val int);
CREATE VIEW ma_135_update_v AS SELECT id, val FROM ma_135_update_base;
CREATE RULE ma_135_update_rule AS
  ON UPDATE TO ma_135_update_v
  DO INSTEAD
  UPDATE ma_135_update_base
     SET val = NEW.val
   WHERE id = OLD.id
  RETURNING id + 1, val;
SELECT pg_get_ruledef(oid)
FROM pg_rewrite
WHERE rulename = 'ma_135_update_rule';
DROP VIEW IF EXISTS ma_135_update_v CASCADE;
DROP TABLE IF EXISTS ma_135_update_base CASCADE;

-- --- Test Case 7 ---
DROP VIEW IF EXISTS ma_135_delete_v CASCADE;
DROP TABLE IF EXISTS ma_135_delete_base CASCADE;
CREATE TABLE ma_135_delete_base (id int PRIMARY KEY, val int);
CREATE VIEW ma_135_delete_v AS SELECT id, val FROM ma_135_delete_base;
CREATE RULE ma_135_delete_rule AS
  ON DELETE TO ma_135_delete_v
  DO INSTEAD
  DELETE FROM ma_135_delete_base
   WHERE id = OLD.id
  RETURNING id + 1, val;
SELECT pg_get_ruledef(oid)
FROM pg_rewrite
WHERE rulename = 'ma_135_delete_rule';
DROP VIEW IF EXISTS ma_135_delete_v CASCADE;
DROP TABLE IF EXISTS ma_135_delete_base CASCADE;

