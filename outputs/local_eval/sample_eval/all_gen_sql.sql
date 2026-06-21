\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_insert_alias CASCADE;
CREATE TABLE test_insert_alias (id INT, val TEXT);

-- Execution
-- This query uses an explicit alias 't' for the target table.
-- ruleutils will deparse this, calling get_insert_query_def, which calls get_rte_alias.
-- Since rte->alias is not NULL, printalias becomes true.
EXPLAIN (VERBOSE, COSTS OFF) INSERT INTO test_insert_alias AS t (id, val) VALUES (1, 'test');

-- Teardown
DROP TABLE IF EXISTS test_insert_alias CASCADE;

-- ===== Test Case 2 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_update_alias CASCADE;
CREATE TABLE test_update_alias (id INT, val TEXT);
INSERT INTO test_update_alias VALUES (1, 'old');

-- Execution
-- This query uses an explicit alias 't' for the target table.
-- ruleutils will deparse this, calling get_update_query_def, which calls get_rte_alias.
-- Since rte->alias is not NULL, printalias becomes true.
EXPLAIN (VERBOSE, COSTS OFF) UPDATE test_update_alias AS t SET val = 'new' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_update_alias CASCADE;

-- ===== Test Case 3 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_delete_alias CASCADE;
CREATE TABLE test_delete_alias (id INT, val TEXT);
INSERT INTO test_delete_alias VALUES (1, 'test');

-- Execution
-- This query uses an explicit alias 't' for the target table.
-- ruleutils will deparse this, calling get_delete_query_def, which calls get_rte_alias.
-- Since rte->alias is not NULL, printalias becomes true.
EXPLAIN (VERBOSE, COSTS OFF) DELETE FROM test_delete_alias AS t WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_delete_alias CASCADE;

-- ===== Test Case 4 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_select_alias CASCADE;
CREATE TABLE test_select_alias (id INT);
INSERT INTO test_select_alias VALUES (1);

-- Execution
-- This query uses an explicit alias 't' which differs from the table name.
-- ruleutils will deparse this, calling get_from_clause_item, which calls get_rte_alias.
-- Since rte->alias is not NULL, printalias becomes true.
EXPLAIN (VERBOSE, COSTS OFF) SELECT * FROM test_select_alias AS t;

-- Teardown
DROP TABLE IF EXISTS test_select_alias CASCADE;

-- ===== Test Case 5 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_with_alias CASCADE;
CREATE TABLE test_with_alias (id INT);
INSERT INTO test_with_alias VALUES (1);

-- Execution
-- This query uses a CTE that references the target table.
-- The main query is an UPDATE on test_with_alias.
-- ruleutils will deparse the UPDATE, calling get_update_query_def -> get_rte_alias.
-- It will also deparse the CTE, potentially exercising get_from_clause_item -> get_rte_alias.
-- Using an alias 't' ensures the alias logic is exercised.
EXPLAIN (VERBOSE, COSTS OFF) WITH cte AS (SELECT id FROM test_with_alias AS t) UPDATE test_with_alias AS t SET id = 2 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_with_alias CASCADE;

