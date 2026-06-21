\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
-- Environment initialization
CREATE TABLE tb_rule_tgt (val INT);
CREATE RULE rule_insert_alias AS ON INSERT TO tb_rule_tgt DO INSTEAD
  INSERT INTO tb_rule_tgt AS my_tgt VALUES (NEW.val);

-- Execution: Trigger get_rte_alias by calling pg_get_ruledef with OID
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_insert_alias';

-- Cleanup
DROP TABLE tb_rule_tgt CASCADE;

-- ===== Test Case 2 (commit 101) =====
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

-- ===== Test Case 3 (commit 101) =====
-- View with no explicit alias on the function
CREATE VIEW vw_func_no_alias AS SELECT * FROM generate_series(5, 7);
SELECT pg_get_viewdef('vw_func_no_alias'::regclass);

-- Cleanup
DROP VIEW vw_func_no_alias CASCADE;

-- ===== Test Case 4 (commit 101) =====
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

-- ===== Test Case 5 (commit 101) =====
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

-- ===== Test Case 6 (commit 101) =====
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

-- ===== Test Case 7 (commit 102) =====
SELECT 1;

-- ===== Test Case 8 (commit 103) =====
SELECT 1;

-- ===== Test Case 9 (commit 104) =====
SELECT 1;

-- ===== Test Case 10 (commit 105) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT PRIMARY KEY, val INT, gen INT GENERATED ALWAYS AS (val * 2) STORED);
CREATE OR REPLACE FUNCTION test_trigger_func() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;

-- Force a column-specific trigger to coerce trigger.c to fetch ExtraUpdatedCols
CREATE TRIGGER test_trigger_1 BEFORE UPDATE OF val ON test_t1 FOR EACH ROW EXECUTE FUNCTION test_trigger_func();
-- Enable replica trigger to probe logical replication behavior
ALTER TABLE test_t1 ENABLE REPLICA TRIGGER test_trigger_1;

INSERT INTO test_t1 (id, val) VALUES (1, 10);

-- Path 1: Standard update
UPDATE test_t1 SET val = 20 WHERE id = 1;

-- Path 2: Upsert path (ON CONFLICT DO UPDATE) to probe alternative initialization flows
INSERT INTO test_t1 (id, val) VALUES (1, 30) ON CONFLICT (id) DO UPDATE SET val = EXCLUDED.val;

-- Path 3: Cursor-based update path
BEGIN;
DECLARE c CURSOR FOR SELECT * FROM test_t1 WHERE id = 1 FOR UPDATE;
FETCH c;
UPDATE test_t1 SET val = 40 WHERE CURRENT OF c;
COMMIT;

-- Path 4: Cross-partition update (Cross-Partition Routing) to trigger dynamic ResultRelInfo creation
DROP TABLE IF EXISTS test_part CASCADE;
CREATE TABLE test_part (id INT, val INT, gen INT GENERATED ALWAYS AS (val * 2) STORED) PARTITION BY LIST (id);
CREATE TABLE test_part_1 PARTITION OF test_part FOR VALUES IN (1);
CREATE TABLE test_part_2 PARTITION OF test_part FOR VALUES IN (2);
CREATE TRIGGER part_trig BEFORE UPDATE OF val ON test_part FOR EACH ROW EXECUTE FUNCTION test_trigger_func();

INSERT INTO test_part (id, val) VALUES (1, 10);
-- Update partition key to move the row from part_1 to part_2
UPDATE test_part SET id = 2, val = 20 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_part CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func CASCADE;

-- ===== Test Case 11 (commit 106) =====
-- Force sort aggregation strategy to trigger phase state initialization logic
SET enable_hashagg = off;

-- Use built-in sequence to generate data, perfectly triggering the length==0 check
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());

-- Teardown
RESET enable_hashagg;

-- ===== Test Case 12 (commit 107) =====
-- Setup
DROP TABLE IF EXISTS test_opt CASCADE;
CREATE TABLE test_opt (id INT, val INT);
INSERT INTO test_opt VALUES (1, 10), (2, 20);

-- Path 1: Trigger pull_up_subqueries_recurse
-- A standard subquery in the FROM clause that the optimizer will pull up
SELECT * FROM (SELECT * FROM test_opt) sub WHERE id = 1;

-- Path 2: Trigger pull_up_sublinks_jointree_recurse
-- A correlated EXISTS sublink that the optimizer will convert to a join tree
SELECT * FROM test_opt t1 WHERE EXISTS (SELECT 1 FROM test_opt t2 WHERE t1.id = t2.id);

-- Path 3: Trigger is_simple_union_all_recurse
-- A UNION ALL subquery in the FROM clause that needs to be flattened
SELECT * FROM (SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt) sub_union;

-- Path 4: Deeply nested subqueries to ensure actual recursion step-in
SELECT * FROM (SELECT * FROM (SELECT * FROM (SELECT * FROM test_opt) s1) s2) s3;

-- Teardown
DROP TABLE IF EXISTS test_opt CASCADE;

-- ===== Test Case 13 (commit 108) =====
-- Setup
DROP TABLE IF EXISTS t1, t2, t3 CASCADE;
CREATE TABLE t1 (a int, val int);
CREATE TABLE t2 (a int, val int);
CREATE TABLE t3 (a int, val int);
INSERT INTO t1 VALUES (1, 10), (2, 20);
INSERT INTO t2 VALUES (1, 100);
INSERT INTO t3 VALUES (2, 200);

-- Path 1: Basic UNION ALL to trigger early return in perform_pullup_replace_vars
-- Ensures the code correctly handles queries without PlaceHolderVars (lastPHId == 0)
SELECT * FROM (SELECT a, val FROM t2 UNION ALL SELECT a, val FROM t3) u;

-- Path 2: LEFT JOIN with a UNION ALL subquery containing expressions
-- Expressions on the nullable side of an outer join generate PlaceHolderVars (PHVs).
-- This forces root->glob->lastPHId != 0, hitting the new conditional substitute_phv_relids calls.
SELECT t1.a, u.expr
FROM t1
LEFT JOIN (
    SELECT a, val + 1 AS expr FROM t2
    UNION ALL
    SELECT a, val + 2 AS expr FROM t3
) u ON t1.a = u.a;

-- Path 3: Lateral JOIN with UNION ALL
-- Lateral references are another way to force PHVs and complex variable replacement during pullup.
SELECT *
FROM t1
LEFT JOIN LATERAL (
    SELECT val FROM t2 WHERE t2.a = t1.a
    UNION ALL
    SELECT val FROM t3 WHERE t3.a = t1.a
) u ON true;

-- Path 4: Simple subquery pull-up mixed with existing PHVs and AppendRelInfo
-- Pulls up a simple subquery after an outer join has established PHVs and a UNION ALL has established append_rel_list.
SELECT *
FROM (
    SELECT t1.a, sub1.expr
    FROM t1
    LEFT JOIN (SELECT a, val + 1 AS expr FROM t2) sub1 ON t1.a = sub1.a
) q1
CROSS JOIN (
    SELECT a FROM t2
    UNION ALL
    SELECT a FROM t3
) q2;

-- Teardown
DROP TABLE IF EXISTS t1, t2, t3 CASCADE;

-- ===== Test Case 14 (commit 109) =====
-- Setup
DROP TABLE IF EXISTS t_idx CASCADE;
DROP TABLE IF EXISTS t_dummy CASCADE;
DROP TABLE IF EXISTS t_part CASCADE;

CREATE TABLE t_idx (a int, b int);
CREATE INDEX ON t_idx (a);
CREATE TABLE t_dummy (a int);

CREATE TABLE t_part (a int, b int) PARTITION BY RANGE (a);
CREATE TABLE t_part_1 PARTITION OF t_part FOR VALUES FROM (0) TO (100) PARTITION BY RANGE (b);
CREATE TABLE t_part_1_1 PARTITION OF t_part_1 FOR VALUES FROM (0) TO (100);
CREATE TABLE t_part_2 PARTITION OF t_part FOR VALUES FROM (100) TO (200);

-- Use 10000 rows to force the cost model to choose Memoize for the inner side
INSERT INTO t_idx SELECT i%100, i%100 FROM generate_series(1, 10000) i;
INSERT INTO t_dummy SELECT i%100 FROM generate_series(1, 100) i;
INSERT INTO t_part_1_1 SELECT i%100, i%100 FROM generate_series(1, 100) i;
INSERT INTO t_part_2 SELECT i%100+100, i%100+100 FROM generate_series(1, 100) i;
ANALYZE t_idx, t_dummy, t_part;

-- Force nested loop join to create parameterized paths
SET enable_hashjoin = off;
SET enable_mergejoin = off;

-- Execution: The planner creates Append over Memoize, triggering reparameterize_path(T_Memoize)
EXPLAIN (COSTS OFF)
SELECT * FROM t_dummy JOIN
  (SELECT * FROM t_idx UNION ALL SELECT * FROM t_part) t
ON t_dummy.a = t.a;

SELECT count(*) FROM t_dummy JOIN
  (SELECT * FROM t_idx UNION ALL SELECT * FROM t_part) t
ON t_dummy.a = t.a;

-- Teardown
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS t_idx CASCADE;
DROP TABLE IF EXISTS t_dummy CASCADE;
DROP TABLE IF EXISTS t_part CASCADE;

-- ===== Test Case 15 (commit 110) =====
SELECT 1;

-- ===== Test Case 16 (commit 111) =====
-- Setup
CREATE TABLE tb_mx_concurrent (pk INT PRIMARY KEY, payload TEXT);
INSERT INTO tb_mx_concurrent VALUES (99, 'initial');

-- Execution: sequential updates in a transaction
BEGIN;
UPDATE tb_mx_concurrent SET payload = 'first update' WHERE pk = 99;
UPDATE tb_mx_concurrent SET payload = 'second update' WHERE pk = 99;
COMMIT;

-- Teardown
DROP TABLE tb_mx_concurrent CASCADE;

-- ===== Test Case 17 (commit 111) =====
-- Setup
CREATE TABLE tb_mx_multi (pk integer primary key, info text) WITH (fillfactor = 75);
INSERT INTO tb_mx_multi VALUES (101, 'base payload');

-- Execution: Create multiple lockers using savepoints
BEGIN;
UPDATE tb_mx_multi SET info = 'update1' WHERE pk = 101;
SAVEPOINT sp1;
SELECT * FROM tb_mx_multi FOR SHARE;
SAVEPOINT sp2;
SELECT * FROM tb_mx_multi FOR SHARE;
RELEASE SAVEPOINT sp1;
UPDATE tb_mx_multi SET info = 'update2' WHERE pk = 101;
COMMIT;

-- Teardown
DROP TABLE tb_mx_multi CASCADE;

-- ===== Test Case 18 (commit 111) =====
-- Setup
CREATE TABLE tb_mx_isolation (id INT PRIMARY KEY, data TEXT);
INSERT INTO tb_mx_isolation VALUES (1, 'test'), (2, 'test2');

-- Test 1: Read Committed with multiple shared locks
SET transaction_isolation = 'read committed';
BEGIN;
SELECT * FROM tb_mx_isolation WHERE id = 1 FOR SHARE;
SELECT * FROM tb_mx_isolation WHERE id = 1 FOR SHARE;
COMMIT;

-- Test 2: Repeatable Read with exclusive and shared locks
SET transaction_isolation = 'repeatable read';
BEGIN;
SELECT * FROM tb_mx_isolation WHERE id = 2 FOR UPDATE;
SAVEPOINT sp;
SELECT * FROM tb_mx_isolation WHERE id = 2 FOR SHARE;
ROLLBACK TO sp;
COMMIT;

-- Reset
RESET transaction_isolation;

-- Teardown
DROP TABLE tb_mx_isolation CASCADE;

-- ===== Test Case 19 (commit 111) =====
-- Setup
CREATE TABLE tb_mx_nowait (key INT PRIMARY KEY, val TEXT);
INSERT INTO tb_mx_nowait SELECT i, 'val'||i FROM generate_series(1, 10) i;

-- Test NOWAIT behavior with exception handling
DO $$
DECLARE
    locked_key INT;
BEGIN
    -- Get an exclusive lock
    SELECT key INTO locked_key FROM tb_mx_nowait WHERE key = 5 FOR UPDATE;

    -- Try to get another lock (should succeed since we already have it)
    SELECT * FROM tb_mx_nowait WHERE key = 5 FOR UPDATE NOWAIT;

    -- Try to get lock on different row with NOWAIT
    BEGIN
        SELECT * FROM tb_mx_nowait WHERE key = 6 FOR UPDATE NOWAIT;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected lock conflict: %', SQLERRM;
    END;
END $$;

-- Teardown
DROP TABLE tb_mx_nowait CASCADE;

-- ===== Test Case 20 (commit 112) =====
-- Setup: Create a regular user and a table owned by superuser
DROP TABLE IF EXISTS test_vac_perm CASCADE;
CREATE TABLE test_vac_perm (id INT);

DROP ROLE IF EXISTS vac_test_user;
CREATE ROLE vac_test_user LOGIN;

-- Execution: Switch to unprivileged user
SET SESSION AUTHORIZATION vac_test_user;

-- 1. Trigger VACUUM branches
VACUUM pg_database;       -- Hits 'reltuple->relisshared' branch
VACUUM pg_class;          -- Hits 'relnamespace == PG_CATALOG_NAMESPACE' branch
VACUUM test_vac_perm;     -- Hits 'else' (regular table) branch

-- 2. Trigger ANALYZE branches
ANALYZE pg_database;      -- Hits 'reltuple->relisshared' branch
ANALYZE pg_class;         -- Hits 'relnamespace == PG_CATALOG_NAMESPACE' branch
ANALYZE test_vac_perm;    -- Hits 'else' (regular table) branch

-- Teardown
RESET SESSION AUTHORIZATION;
DROP TABLE test_vac_perm CASCADE;
DROP ROLE vac_test_user;

-- ===== Test Case 21 (commit 113) =====
-- Setup
DROP TABLE IF EXISTS test_endpoint_limit CASCADE;
CREATE TABLE test_endpoint_limit (
  id integer PRIMARY KEY,
  filler text
) WITH (fillfactor = 10);

-- Insert some survivor tuples so the index and stats are populated initially
INSERT INTO test_endpoint_limit SELECT i, 'survivor' FROM generate_series(1, 10) AS g(i);
ANALYZE test_endpoint_limit;

-- Create many dead extremal tuples spanning far more than 100 heap pages.
-- Inserting 5000 rows with fillfactor=10 guarantees it spans hundreds of pages.
BEGIN;
INSERT INTO test_endpoint_limit
SELECT 100000 + i, repeat('a', 100) FROM generate_series(1, 5000) AS g(i);
ROLLBACK;

-- Execution: Trigger the planner.
-- It needs the max value of 'id', so it scans the index backwards.
-- It will encounter 5000 dead tuples across > 100 pages and trigger the break.
EXPLAIN SELECT * FROM test_endpoint_limit WHERE id > 100000;

-- Teardown
DROP TABLE IF EXISTS test_endpoint_limit CASCADE;

-- ===== Test Case 22 (commit 114) =====
-- Setup: Create a table and a HASH index (not default btree)
DROP TABLE IF EXISTS hash_split_test CASCADE;
CREATE TABLE hash_split_test (id INT);
CREATE INDEX hash_split_idx ON hash_split_test USING hash (id);

-- Execution: Insert enough rows to massively overflow the initial hash buckets and force splits
INSERT INTO hash_split_test SELECT generate_series(1, 50000);

-- Teardown
DROP TABLE IF EXISTS hash_split_test CASCADE;

-- ===== Test Case 23 (commit 115) =====
-- Setup: Create table and generate visibility map changes
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 200) AS g;

-- Generate heap visibility WAL records through VACUUM
CHECKPOINT;
VACUUM (FREEZE) probe_115_visible;

-- Update and vacuum to trigger visibility changes
UPDATE probe_115_visible SET payload = repeat('u', 100) WHERE id <= 50;
VACUUM probe_115_visible;

-- Verify data
SELECT count(*) FROM probe_115_visible;

-- Teardown
DROP TABLE IF EXISTS probe_115_visible CASCADE;

-- ===== Test Case 24 (commit 115) =====
-- Setup
DROP TABLE IF EXISTS vm_test CASCADE;
CREATE TABLE vm_test (id INT, data TEXT);
INSERT INTO vm_test SELECT i, repeat('x', 50) FROM generate_series(1, 100) i;

-- Update some rows to create visibility variation
UPDATE vm_test SET data = repeat('y', 50) WHERE id <= 30;

-- Vacuum to update visibility map
VACUUM ANALYZE vm_test;

-- Check visibility map status
SELECT schemaname, tablename, n_live_tup, n_dead_tup
FROM pg_stat_user_tables
WHERE tablename = 'vm_test';

-- Teardown
DROP TABLE vm_test CASCADE;

-- ===== Test Case 25 (commit 115) =====
-- Setup
DROP TABLE IF EXISTS tx_vis_test CASCADE;
CREATE TABLE tx_vis_test (key INT PRIMARY KEY, val TEXT);

-- Insert and rollback to create dead tuples
BEGIN;
INSERT INTO tx_vis_test VALUES (1, 'dead');
ROLLBACK;

-- Insert successful data
INSERT INTO tx_vis_test VALUES (2, 'live');

-- Vacuum to clean up dead tuples
VACUUM tx_vis_test;

-- Verify only live tuple exists
SELECT * FROM tx_vis_test;

-- Teardown
DROP TABLE tx_vis_test CASCADE;

-- ===== Test Case 26 (commit 116) =====
-- Setup: Create a function with an intentional syntax error
CREATE OR REPLACE FUNCTION fn_syntax_err_normal() RETURNS INT LANGUAGE SQL AS $$
  -- Intentional syntax error to trigger match_prosrc_to_query
  SELECT * FROM ;
$$;

-- Teardown: Clean up the broken function
DROP FUNCTION IF EXISTS fn_syntax_err_normal();

-- ===== Test Case 27 (commit 116) =====
-- Disable function body validation
SET check_function_bodies = off;

-- Create a function with invalid SQL that won't be validated immediately
CREATE OR REPLACE FUNCTION fn_invalid_deferred(int) RETURNS int LANGUAGE SQL AS $$
  SELECT $1 + * ERROR_HERE;
$$;

-- Attempt to use the function (will trigger validation and error)
DO $$
BEGIN
    BEGIN
        PERFORM fn_invalid_deferred(42);
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected validation error: %', SQLERRM;
    END;
END $$;

-- Re-enable validation and cleanup
SET check_function_bodies = on;
DROP FUNCTION IF EXISTS fn_invalid_deferred(int);

-- ===== Test Case 28 (commit 116) =====
-- Setup
CREATE TABLE test_trigger_tgt (id INT, val TEXT);

-- Create a trigger function that references a non-existent function
CREATE OR REPLACE FUNCTION trg_validator_broken() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    -- This will trigger validation error when executed
    PERFORM non_existent_function(NEW.id);
    RETURN NEW;
END;
$$;

-- Attach trigger (will succeed since we're not validating)
CREATE TRIGGER trg_broken BEFORE INSERT ON test_trigger_tgt
    FOR EACH ROW EXECUTE FUNCTION trg_validator_broken();

-- Attempt to insert (will trigger validation error)
DO $$
BEGIN
    BEGIN
        INSERT INTO test_trigger_tgt VALUES (1, 'test');
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error: %', SQLERRM;
    END;
END $$;

-- Teardown
DROP TABLE test_trigger_tgt CASCADE;
DROP FUNCTION IF EXISTS trg_validator_broken();

-- ===== Test Case 29 (commit 116) =====
-- Test 1: Missing column reference
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT ';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Parser error caught: %', SQLERRM;
    END;
END $$;

-- Test 2: Invalid operator
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT 1 + ';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Parser error caught: %', SQLERRM;
    END;
END $$;

-- Test 3: Unterminated string
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT ''test';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Parser error caught: %', SQLERRM;
    END;
END $$;

-- ===== Test Case 30 (commit 117) =====
-- Path 1: Trigger CloneFkReferencing
-- The partitioned table REFERENCES another table.
DROP TABLE IF EXISTS pk_tbl CASCADE;
DROP TABLE IF EXISTS fk_parted CASCADE;
CREATE TABLE pk_tbl (id INT PRIMARY KEY);
CREATE TABLE fk_parted (id INT, pk_id INT REFERENCES pk_tbl(id)) PARTITION BY LIST (id);
CREATE TABLE fk_part1 PARTITION OF fk_parted FOR VALUES IN (1);
CREATE TABLE fk_part2 (id INT, pk_id INT);
ALTER TABLE fk_parted ATTACH PARTITION fk_part2 FOR VALUES IN (2);

-- Path 2: Trigger CloneFkReferenced
-- The partitioned table is REFERENCED BY another table.
DROP TABLE IF EXISTS pk_parted CASCADE;
DROP TABLE IF EXISTS fk_tbl CASCADE;
CREATE TABLE pk_parted (id INT PRIMARY KEY) PARTITION BY LIST (id);
CREATE TABLE pk_part1 PARTITION OF pk_parted FOR VALUES IN (1);
CREATE TABLE fk_tbl (id INT, pk_id INT REFERENCES pk_parted(id));
CREATE TABLE pk_part2 (id INT NOT NULL);
ALTER TABLE pk_parted ATTACH PARTITION pk_part2 FOR VALUES IN (2);

-- Path 3: Trigger ATExecDetachPartition
-- Detaching a partition that is involved in foreign keys forces the engine to reconstruct constraints.
ALTER TABLE fk_parted DETACH PARTITION fk_part1;
ALTER TABLE pk_parted DETACH PARTITION pk_part1;

-- Teardown
DROP TABLE IF EXISTS pk_tbl CASCADE;
DROP TABLE IF EXISTS fk_parted CASCADE;
DROP TABLE IF EXISTS pk_parted CASCADE;
DROP TABLE IF EXISTS fk_tbl CASCADE;

-- ===== Test Case 31 (commit 118) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);

-- Execution: Attempt to create a non-ON-SELECT rule named "_RETURN" (triggers the patch line)
DO $$
BEGIN
    BEGIN
        EXECUTE 'CREATE RULE "_RETURN" AS ON INSERT TO test_t1 DO INSTEAD NOTHING;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error successfully caught: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 32 (commit 118) =====
-- Setup
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
CREATE VIEW test_v1 AS SELECT * FROM test_t2;

-- Execution: Attempt to overwrite view's _RETURN rule with non-ON-SELECT rule (triggers the patch line)
DO $$
BEGIN
    BEGIN
        EXECUTE 'CREATE OR REPLACE RULE "_RETURN" AS ON UPDATE TO test_v1 DO INSTEAD NOTHING;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error successfully caught: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- ===== Test Case 33 (commit 118) =====
-- Setup
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);

-- Execution: This converts test_t3 from a TABLE to a VIEW implicitly
CREATE RULE "_RETURN" AS ON SELECT TO test_t3 DO INSTEAD SELECT * FROM test_t3;

-- Teardown: Must use DROP VIEW because the table is now a view!
DROP VIEW IF EXISTS test_t3 CASCADE;

-- ===== Test Case 34 (commit 119) =====
-- Setup
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a'), (3, 1, 'b'), (4, 2, 'c'), (5, 3, 'd'), (6, 4, 'e');

-- Recursive CTE with constant initial value (the planner folds RowExpr into Const)
-- EXPLAIN VERBOSE triggers get_name_for_var_field on the recursive reference
EXPLAIN VERBOSE
WITH RECURSIVE tree(id, depth) AS (
    SELECT 1, 0
    UNION ALL
    SELECT g.id, t.depth + 1
    FROM graph_nodes g JOIN tree t ON g.parent = t.id
)
SELECT * FROM tree;

-- Same pattern with explicit RowExpr
EXPLAIN VERBOSE
WITH RECURSIVE walk AS (
    SELECT 1 AS node_id, ARRAY[1] AS path
    UNION ALL
    SELECT g.id, w.path || g.id
    FROM graph_nodes g JOIN walk w ON g.parent = w.node_id
    WHERE NOT g.id = ANY(w.path)
)
SELECT * FROM walk;

-- Teardown
DROP TABLE IF EXISTS graph_nodes CASCADE;

-- ===== Test Case 35 (commit 119) =====
-- Setup
DROP TABLE IF EXISTS hierarchy CASCADE;
CREATE TABLE hierarchy(id int PRIMARY KEY, mgr_id int, name text);
INSERT INTO hierarchy VALUES (1, NULL, 'CEO'), (2, 1, 'VP1'), (3, 1, 'VP2'), (4, 2, 'M1'), (5, 2, 'M2'), (6, 3, 'M3');

-- Recursive CTE starting with all constants
EXPLAIN VERBOSE
WITH RECURSIVE org AS (
    SELECT 1 AS emp_id, 'CEO'::text AS title, 0 AS level
    UNION ALL
    SELECT h.id, h.name, o.level + 1
    FROM hierarchy h JOIN org o ON h.mgr_id = o.emp_id
)
SELECT * FROM org ORDER BY level, emp_id;

-- Recursive CTE with EXPLAIN VERBOSE and complex expressions
EXPLAIN VERBOSE
WITH RECURSIVE tree AS (
    SELECT 1 AS node, '{1}'::int[] AS ancestors, 0 AS depth
    UNION ALL
    SELECT h.id, t.ancestors || h.id, t.depth + 1
    FROM hierarchy h JOIN tree t ON h.mgr_id = t.node
    WHERE NOT h.id = ANY(t.ancestors)
)
SELECT * FROM tree ORDER BY depth;

-- Recursive CTE with constant RowExpr that gets folded
EXPLAIN VERBOSE
WITH RECURSIVE walk(start_id, current_id, steps) AS (
    SELECT 1, 1, 0
    UNION ALL
    SELECT w.start_id, h.id, w.steps + 1
    FROM hierarchy h JOIN walk w ON h.mgr_id = w.current_id
    WHERE w.steps < 10
)
SELECT * FROM walk ORDER BY steps;

-- Teardown
DROP TABLE IF EXISTS hierarchy CASCADE;

-- ===== Test Case 36 (commit 120) =====
-- Initialization
CREATE TABLE primary_records (col_alpha INT, col_beta INT);
CREATE TABLE secondary_audit (audit_id INT, audit_code INT);
CREATE VIEW vw_primary_entry AS SELECT * FROM primary_records;
CREATE RULE rule_audit_sync AS ON INSERT TO vw_primary_entry DO ALSO INSERT INTO secondary_audit VALUES (DEFAULT, DEFAULT);
-- Action: Insert multiple records using VALUES into the view to fire the DO ALSO rule
INSERT INTO vw_primary_entry VALUES (10, 20), (DEFAULT, 30);
-- Cleanup

-- ===== Test Case 37 (commit 120) =====
CREATE TABLE inventory_stock (item_key int, stock_qty int DEFAULT 50);
CREATE VIEW vw_active_inventory AS SELECT item_key, stock_qty FROM inventory_stock;
INSERT INTO vw_active_inventory (item_key, stock_qty) VALUES (101, DEFAULT), (102, 999), (103, DEFAULT);

-- ===== Test Case 38 (commit 121) =====
-- Setup: Clean existing tables
DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

-- 1. Create partitioned table with PK containing partition key, and self-referencing FK
CREATE TABLE test_self_fk (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk PRIMARY KEY (id),
    CONSTRAINT fk_self FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
) PARTITION BY RANGE (id);

-- 2. Create partitions to trigger constraint cloning
-- This invokes get_relation_idx_constraint_oid which now correctly ignores foreign key constraints
CREATE TABLE test_self_fk_p1 PARTITION OF test_self_fk FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_fk_p2 PARTITION OF test_self_fk FOR VALUES FROM (100) TO (200);

-- 3. Create a standalone partition with matching constraints to test manual ATTACH matching
CREATE TABLE test_self_fk_p3 (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk_p3 PRIMARY KEY (id),
    CONSTRAINT fk_self_p3 FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
);

-- This ATTACH statement triggers constraint verification and index matching paths
ALTER TABLE test_self_fk ATTACH PARTITION test_self_fk_p3 FOR VALUES FROM (200) TO (300);

-- 4. Detach partition to ensure clean teardown
ALTER TABLE test_self_fk DETACH PARTITION test_self_fk_p3;

-- Teardown
DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

-- ===== Test Case 39 (commit 122) =====
-- Setup: Create a table with enough data to optionally trigger parallelism later
DROP TABLE IF EXISTS test_agg_ref CASCADE;
CREATE TABLE test_agg_ref (id int, val text, num numeric);
INSERT INTO test_agg_ref SELECT i % 10, 'text_val_' || i, i::numeric * 1.5 FROM generate_series(1, 2000) i;

-- Execution 1: Standard Aggregation (Hits finalize_aggregate)
-- max(text) and sum(numeric) transition functions do not have finalfns.
SELECT max(val), sum(num), min(val) FROM test_agg_ref;

-- Execution 2: Group By Aggregation (HashAgg / GroupAgg)
SELECT id, max(val), sum(num) FROM test_agg_ref GROUP BY id;

-- ===== Test Case 40 (commit 122) =====
-- Force parallel query execution to trigger partial aggregation
SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;

-- Execution 3: Parallel Partial Aggregation
EXPLAIN SELECT max(val), sum(num) FROM test_agg_ref;
SELECT max(val), sum(num) FROM test_agg_ref;

-- Reset GUCs
RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
RESET min_parallel_table_scan_size;

-- ===== Test Case 41 (commit 122) =====
-- Execution 4: Window function aggregation
SELECT id, max(val) OVER (PARTITION BY id), sum(num) OVER (PARTITION BY id) FROM test_agg_ref limit 10;

-- Teardown
DROP TABLE IF EXISTS test_agg_ref CASCADE;

-- ===== Test Case 42 (commit 123) =====
-- Initialize data
DROP TABLE IF EXISTS tb_race_sim CASCADE;
CREATE TABLE tb_race_sim (pk INT PRIMARY KEY, payload TEXT);
INSERT INTO tb_race_sim SELECT x, 'base_data' FROM generate_series(1, 80) x;

-- Sequential updates in transaction
BEGIN;
UPDATE tb_race_sim SET payload = 'locked_tuple' WHERE pk = 10;
UPDATE tb_race_sim SET payload = 'trigger_other_buffer' WHERE pk = 5;
COMMIT;

-- Test concurrent-style updates with savepoints
BEGIN;
UPDATE tb_race_sim SET payload = 'save1' WHERE pk = 20;
SAVEPOINT sp1;
UPDATE tb_race_sim SET payload = 'save2' WHERE pk = 20;
ROLLBACK TO sp1;
UPDATE tb_race_sim SET payload = 'final' WHERE pk = 20;
COMMIT;

-- Teardown
DROP TABLE tb_race_sim CASCADE;

-- ===== Test Case 43 (commit 123) =====
-- Initialize close-to-full pages
DROP TABLE IF EXISTS tb_fsm_exhaust CASCADE;
CREATE TABLE tb_fsm_exhaust (row_id INT PRIMARY KEY, chunk TEXT);
INSERT INTO tb_fsm_exhaust SELECT x, repeat('A', 1200) FROM generate_series(1, 50) x;

-- Consume space and test free space map
UPDATE tb_fsm_exhaust SET chunk = repeat('B', 2200) WHERE row_id = 1;

-- Execute large update that may require page split
UPDATE tb_fsm_exhaust SET chunk = repeat('C', 3500) WHERE row_id = 2;

-- Check table size and statistics
SELECT pg_size_pretty(pg_total_relation_size('tb_fsm_exhaust'));

-- Teardown
DROP TABLE tb_fsm_exhaust CASCADE;

-- ===== Test Case 44 (commit 123) =====
-- Setup stress table with low fillfactor
DROP TABLE IF EXISTS tb_hio_stress CASCADE;
CREATE TABLE tb_hio_stress (key_id int, filler text) WITH (fillfactor=15);
INSERT INTO tb_hio_stress SELECT i, repeat('X', 40) FROM generate_series(1, 300) i;
VACUUM (FREEZE) tb_hio_stress;

-- Perform chaotic updates to exercise free space management
DO $$ BEGIN
    FOR m IN 1..120 LOOP
        UPDATE tb_hio_stress SET filler=repeat('Y', 250) WHERE key_id=((random()*299)::int+1);
    END LOOP;
END $$;

-- Insert additional data to test page allocation
INSERT INTO tb_hio_stress SELECT 800000+(random()*99999)::int, repeat('Z', 180) FROM generate_series(1, 50);

-- Check final statistics
SELECT count(*), pg_size_pretty(pg_total_relation_size('tb_hio_stress')) FROM tb_hio_stress;

DROP TABLE tb_hio_stress CASCADE;

-- ===== Test Case 45 (commit 123) =====
-- Setup table for heap allocation testing
DROP TABLE IF EXISTS tb_alloc_test CASCADE;
CREATE TABLE tb_alloc_test (uid int, block text) WITH (fillfactor=70);
INSERT INTO tb_alloc_test SELECT v, repeat('K', 1600) FROM generate_series(1, 20) AS v;
VACUUM (FREEZE) tb_alloc_test;

-- Test HOT (Heap Only Tuple) updates
DO $$
DECLARE
    i INT;
BEGIN
    FOR i IN 1..50 LOOP
        UPDATE tb_alloc_test SET block = repeat('L', 1600) WHERE uid = (i % 20) + 1;
        IF i % 10 = 0 THEN
            ANALYZE tb_alloc_test;
        END IF;
    END LOOP;
END $$;

-- Insert more data to test page splitting
INSERT INTO tb_alloc_test SELECT v + 100, repeat('M', 1600) FROM generate_series(1, 10) AS v;

-- Check statistics
SELECT pg_size_pretty(pg_total_relation_size('tb_alloc_test'));

-- Teardown
DROP TABLE tb_alloc_test CASCADE;

-- ===== Test Case 46 (commit 123) =====
-- Setup
DROP TABLE IF EXISTS lock_pattern_test CASCADE;
CREATE TABLE lock_pattern_test (id INT PRIMARY KEY, data TEXT) WITH (fillfactor=50);
INSERT INTO lock_pattern_test SELECT i, repeat('P', 500) FROM generate_series(1, 100) i;

-- Test 1: Update with FOR UPDATE followed by regular update
BEGIN;
SELECT * FROM lock_pattern_test WHERE id = 1 FOR UPDATE;
UPDATE lock_pattern_test SET data = repeat('Q', 500) WHERE id = 1;
COMMIT;

-- Test 2: Multiple updates in same transaction
BEGIN;
UPDATE lock_pattern_test SET data = repeat('R', 500) WHERE id = 2;
UPDATE lock_pattern_test SET data = repeat('S', 500) WHERE id = 2;
UPDATE lock_pattern_test SET data = repeat('T', 500) WHERE id = 2;
COMMIT;

-- Test 3: Update with savepoint rollback
BEGIN;
UPDATE lock_pattern_test SET data = repeat('U', 500) WHERE id = 3;
SAVEPOINT sp;
UPDATE lock_pattern_test SET data = repeat('V', 500) WHERE id = 3;
ROLLBACK TO sp;
UPDATE lock_pattern_test SET data = repeat('W', 500) WHERE id = 3;
COMMIT;

-- Teardown
DROP TABLE lock_pattern_test CASCADE;

-- ===== Test Case 47 (commit 124) =====
SELECT 1;

-- ===== Test Case 48 (commit 125) =====
-- Setup
CREATE TABLE session_cleanup_logs (session_id INT PRIMARY KEY, status TEXT);
INSERT INTO session_cleanup_logs VALUES (100, 'active');

-- Force page to be all visible, then delete
VACUUM session_cleanup_logs;
BEGIN;
DELETE FROM session_cleanup_logs WHERE session_id = 100;
COMMIT;

-- Teardown
DROP TABLE session_cleanup_logs;

-- ===== Test Case 49 (commit 125) =====
CREATE TABLE device_registry (dev_code integer, dev_name text);
INSERT INTO device_registry VALUES (99, 'router');
DELETE FROM device_registry WHERE dev_code = 99;
DROP TABLE device_registry;

-- ===== Test Case 50 (commit 125) =====
CREATE TABLE archive_metrics (metric_id integer, metric_val text);
INSERT INTO archive_metrics VALUES (50, 'cpu_load');
VACUUM archive_metrics;
DELETE FROM archive_metrics WHERE metric_id = 50;
DROP TABLE archive_metrics;

-- ===== Test Case 51 (commit 125) =====
CREATE TABLE batch_queue (queue_id integer);
INSERT INTO batch_queue SELECT generate_series(1001,1010);
DELETE FROM batch_queue WHERE queue_id = 1005;
DROP TABLE batch_queue;

-- ===== Test Case 52 (commit 125) =====
CREATE TABLE concurrent_locks_test (tx_id integer primary key, tx_state text);
INSERT INTO concurrent_locks_test VALUES (88, 'pending');

-- Simulate concurrent access using savepoints
BEGIN;
SELECT tx_id FROM concurrent_locks_test WHERE tx_id = 88 FOR SHARE;
SAVEPOINT sp1;
SELECT tx_id FROM concurrent_locks_test WHERE tx_id = 88 FOR SHARE;
RELEASE SAVEPOINT sp1;
DELETE FROM concurrent_locks_test WHERE tx_id = 88;
COMMIT;

DROP TABLE concurrent_locks_test;

-- ===== Test Case 53 (commit 125) =====
CREATE TABLE standard_deletion_chk (seq_num int);
INSERT INTO standard_deletion_chk VALUES (11),(22),(33);
DELETE FROM standard_deletion_chk WHERE seq_num=22;
DROP TABLE standard_deletion_chk;

-- ===== Test Case 54 (commit 126) =====
-- Setup: Create a table with enough rows to enable parallel scan
DROP TABLE IF EXISTS test_shutdown_node CASCADE;
CREATE TABLE test_shutdown_node (id INT);
INSERT INTO test_shutdown_node SELECT generate_series(1, 10000);

-- Force Parallel Query by dropping cost thresholds to 0
SET max_parallel_workers_per_gather = 2;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;
SET force_parallel_mode = on;

-- Execution: EXPLAIN ANALYZE forces instrumentation (node->instrument != NULL)
-- The parallel Gather node will call ExecShutdownNode on its child subplans when finishing.
EXPLAIN ANALYZE SELECT COUNT(*) FROM test_shutdown_node;

-- Execution 2: Early cursor close to trigger subplan abort (belt-and-suspenders approach)
BEGIN;
DECLARE c_shutdown CURSOR FOR SELECT * FROM test_shutdown_node;
FETCH 10 FROM c_shutdown;
CLOSE c_shutdown;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_shutdown_node CASCADE;

-- ===== Test Case 55 (commit 127) =====
-- Setup: Create referenced table and a partitioned parent table with an explicitly named FK
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
CREATE TABLE parent_tbl (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);

-- Execution 1: No name conflict. Child has no constraints.
-- This hits the 'else' branch: fkconstraint->conname = pstrdup(NameStr(constrForm->conname));
CREATE TABLE child_no_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE parent_tbl ATTACH PARTITION child_no_conflict FOR VALUES FROM (1) TO (100);

-- Execution 2: Name conflict. Child has a CHECK constraint with the exact same name.
-- This hits the 'if' branch: ChooseConstraintName(...) is called after fk_attrs is populated.
CREATE TABLE child_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_conflict ADD CONSTRAINT my_fk_name CHECK (id > 0);
ALTER TABLE parent_tbl ATTACH PARTITION child_conflict FOR VALUES FROM (100) TO (200);

-- Teardown
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;

-- ===== Test Case 56 (commit 128) =====
-- Setup: Create a partitioned table with a text column (to exercise collations)
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;
CREATE TABLE parent_idx_tbl (id INT, txt TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_idx_tbl_1 PARTITION OF parent_idx_tbl FOR VALUES FROM (1) TO (100);
CREATE TABLE child_idx_tbl_2 PARTITION OF parent_idx_tbl FOR VALUES FROM (100) TO (200);

INSERT INTO parent_idx_tbl VALUES (50, 'Hello'), (150, 'World');

-- Execution Phase 1: Create an index on the child partition FIRST.
-- We use an expression (lower) and a predicate (WHERE id > 0) to specifically
-- exercise the "expression preprocessing" mentioned in the commit message.
CREATE INDEX child_idx_1 ON child_idx_tbl_1 (lower(txt)) WHERE id > 0;

-- Execution Phase 2: Create the matching index on the parent.
-- This forces DefineIndex to iterate partitions, open the parent index,
-- call BuildIndexInfo on it (which preprocesses the lower() and id>0),
-- and finally pass parentIndex->rd_indcollation/rd_opfamily to CompareIndexInfo.
CREATE INDEX parent_idx ON parent_idx_tbl (lower(txt)) WHERE id > 0;

-- Teardown
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;

-- ===== Test Case 57 (commit 129) =====
-- Setup: Disable other join types, minimal work_mem
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';
CREATE TABLE test_tiny_hash (id INT, val TEXT);
INSERT INTO test_tiny_hash VALUES (1, 'x');
ANALYZE test_tiny_hash;
-- Execution: Self hash join on 1-row table with 64kB work_mem
-- The inner relation is so small that hash_table_bytes may be <= bucket_size
SELECT count(*) FROM test_tiny_hash t1 JOIN test_tiny_hash t2 ON t1.id = t2.id;
-- Teardown
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 58 (commit 129) =====
SET max_parallel_workers_per_gather = 0;
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';
CREATE TABLE v21_129_outer (id integer);
CREATE TABLE v21_129_inner (id integer, padding char(20000));
INSERT INTO v21_129_outer SELECT i % 80 + 1 FROM generate_series(1, 5000) AS g(i);
INSERT INTO v21_129_inner (id) SELECT i FROM generate_series(1, 80) AS g(i);
ANALYZE v21_129_outer;
ANALYZE v21_129_inner;
SELECT count(padding)
FROM v21_129_outer LEFT JOIN v21_129_inner USING (id);
RESET max_parallel_workers_per_gather;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 59 (commit 130) =====
-- Turn on parse tree debugging. This forces nodeToString() to be called on the raw
-- parse tree, which contains the 'Constraint' node, directly hitting _outConstraint.
SET debug_print_parse = on;

-- Setup: Create a table with a valid check constraint (initially_valid = true)
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;
CREATE TABLE test_outfuncs_chk (a INT, CONSTRAINT chk_valid CHECK (a > 0));

-- Execution: Add a NOT VALID check constraint (skip_validation = true)
-- The parse tree of this utility command will be dumped to the server log.
ALTER TABLE test_outfuncs_chk ADD CONSTRAINT chk_not_valid CHECK (a < 100) NOT VALID;

-- Teardown and reset GUC
SET debug_print_parse = off;
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;

-- ===== Test Case 60 (commit 131) =====
SELECT 1;

-- ===== Test Case 61 (commit 132) =====
-- Setup: Create base tables
DROP TABLE IF EXISTS t132_1, t132_2, t132_3 CASCADE;
CREATE TABLE t132_1 (id INT);
CREATE TABLE t132_2 (id INT);
CREATE TABLE t132_3 (id INT);
INSERT INTO t132_1 VALUES (1);
INSERT INTO t132_2 VALUES (1);
INSERT INTO t132_3 VALUES (1);

-- Execution 1: Standard join.
-- Creates an RTE_JOIN with alias == NULL, hitting the 'continue' skip logic.
-- Validates that the parser correctly finds and locks the base table t132_1.
SELECT *
FROM t132_1
JOIN t132_2 ON t132_1.id = t132_2.id
FOR UPDATE OF t132_1;

-- Execution 2: The exact bug scenario from the commit message.
-- The base table t132_3 is deliberately aliased as 'unnamed_join'.
-- The parser will encounter the unnamed join RTE first, skip it using the newly added code,
-- and successfully lock the base table aliased as 'unnamed_join'.
SELECT *
FROM t132_1
JOIN t132_2 ON t132_1.id = t132_2.id
JOIN t132_3 AS unnamed_join ON t132_1.id = unnamed_join.id
FOR UPDATE OF unnamed_join;

-- Teardown
DROP TABLE IF EXISTS t132_1, t132_2, t132_3 CASCADE;

-- ===== Test Case 62 (commit 133) =====
-- Setup: create complex dependency graph

-- Create base tables
CREATE TABLE oid_base (id int PRIMARY KEY, val text);
CREATE TABLE oid_child1 (id int PRIMARY KEY REFERENCES oid_base(id), extra int);
CREATE TABLE oid_child2 (id int PRIMARY KEY REFERENCES oid_base(id), data text);
CREATE TABLE oid_grandchild (
    c1_id int REFERENCES oid_child1(id),
    c2_id int REFERENCES oid_child2(id),
    PRIMARY KEY (c1_id, c2_id)
);

-- Create composite type and function (more OID tracking)
CREATE TYPE oid_composite_type AS (a int, b text);
CREATE FUNCTION oid_func_multi() RETURNS SETOF oid_base AS $$
    SELECT * FROM oid_base;
$$ LANGUAGE SQL;

-- Insert data and run queries that touch all objects
INSERT INTO oid_base SELECT g, 'v' || g FROM generate_series(1, 20) g;
INSERT INTO oid_child1 SELECT g, g*10 FROM generate_series(1, 10) g;
INSERT INTO oid_child2 SELECT g, 'd' || g FROM generate_series(1, 10) g;
INSERT INTO oid_grandchild SELECT g, g FROM generate_series(1, 5) g;

-- Query that references all objects (builds OID lists)
SELECT b.id, c1.extra, c2.data
FROM oid_base b
JOIN oid_child1 c1 ON b.id = c1.id
JOIN oid_child2 c2 ON b.id = c2.id
JOIN oid_grandchild gc ON c1.id = gc.c1_id AND c2.id = gc.c2_id;

SELECT * FROM oid_func_multi();

-- Teardown

-- ===== Test Case 63 (commit 134) =====
SELECT 1;

-- ===== Test Case 64 (commit 135) =====
-- Setup
DROP TABLE IF EXISTS test_rule_t CASCADE;
CREATE TABLE test_rule_t (id INT);

-- 1. Create a view with a SetOp (UNION) and an unnamed expression (yields ?column?)
CREATE VIEW test_rule_v_setop AS SELECT 1+1 UNION SELECT 2+2;

-- 2. Create a view to attach INSTEAD OF rules with RETURNING clauses
CREATE VIEW test_rule_v_dml AS SELECT * FROM test_rule_t;
CREATE RULE r_ins AS ON INSERT TO test_rule_v_dml DO INSTEAD INSERT INTO test_rule_t VALUES (NEW.id) RETURNING 1+1;
CREATE RULE r_upd AS ON UPDATE TO test_rule_v_dml DO INSTEAD UPDATE test_rule_t SET id = NEW.id RETURNING 1+1;
CREATE RULE r_del AS ON DELETE TO test_rule_v_dml DO INSTEAD DELETE FROM test_rule_t RETURNING 1+1;

-- Execution: Trigger ruleutils.c get_setop_query
SELECT pg_get_viewdef('test_rule_v_setop'::regclass);

-- Execution: Trigger ruleutils.c get_insert/update/delete_query_def
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename IN ('r_ins', 'r_upd', 'r_del');

-- Teardown
DROP VIEW IF EXISTS test_rule_v_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_dml CASCADE;
DROP TABLE IF EXISTS test_rule_t CASCADE;

-- ===== Test Case 65 (commit 136) =====
-- Setup / Teardown (Pre-cleanup)
DROP OPERATOR CLASS IF EXISTS test_opclass_implicit USING btree CASCADE;
DROP OPERATOR FAMILY IF EXISTS test_opfam_explicit USING btree CASCADE;

-- Execution 1: Explicitly create Operator Family.
-- This hits DefineOpFamily -> modified CreateOpFamily call.
CREATE OPERATOR FAMILY test_opfam_explicit USING btree;

-- Execution 2: Implicitly create Operator Family via Operator Class.
-- By omitting the 'FAMILY' clause, DefineOpClass will dynamically allocate a CreateOpFamilyStmt
-- and pass it to CreateOpFamily. This hits the core bug fix.
CREATE OPERATOR CLASS test_opclass_implicit FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- Teardown: Clean up both to keep the database pristine.
DROP OPERATOR CLASS test_opclass_implicit USING btree CASCADE;
DROP OPERATOR FAMILY test_opfam_explicit USING btree CASCADE;

-- ===== Test Case 66 (commit 137) =====
-- Setup: Create a zero-column table and insert a default row
DROP TABLE IF EXISTS zero_col_tab CASCADE;
CREATE TABLE zero_col_tab ();
INSERT INTO zero_col_tab DEFAULT VALUES;

-- Execution Case 1: Simple scalar subquery with zero-column expansion
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT (VALUES (zero_col_tab.*)) FROM zero_col_tab';
    EXCEPTION WHEN OTHERS THEN
        -- We expect a "subquery must return only one column" error
        -- Catching this confirms that the parser processed the clause without core dumping
        RAISE NOTICE 'Expected error handled successfully in case 1: %', SQLERRM;
    END;
END;
$$;

-- Execution Case 2: Join variant with zero-column expansion
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT * FROM (VALUES (NULL)) v(a) LEFT JOIN zero_col_tab t ON true WHERE (VALUES (t.*)) IS NOT NULL';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error handled successfully in case 2: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS zero_col_tab CASCADE;

-- ===== Test Case 67 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS base_table_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_138 CASCADE;

CREATE TABLE base_table_138 (
    id INT PRIMARY KEY,
    name VARCHAR(50),
    value INT
);

INSERT INTO base_table_138 VALUES
  (1, 'Alice', 100), (2, 'Bob', 200), (3, 'Charlie', 300);

-- Create materialized view
CREATE MATERIALIZED VIEW mv_138 AS
SELECT * FROM base_table_138;

-- Execution: REFRESH MATERIALIZED VIEW
-- This triggers Lines 170, 177-180:
# Line 170: relowner = matviewRel->rd_rel->relowner;
# Line 177: GetUserIdAndSecContext(&save_userid, &save_sec_context);
# Line 178: SetUserIdAndSecContext(relowner,
# Line 179: save_sec_context | SECURITY_RESTRICTED_OPERATION);
# Line 180: save_nestlevel = NewGUCNestLevel();
REFRESH MATERIALIZED VIEW mv_138;

-- Verify
SELECT * FROM mv_138 ORDER BY id;

-- Teardown
DROP TABLE IF EXISTS base_table_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_138 CASCADE;

-- ===== Test Case 68 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS products_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_products_138 CASCADE;

CREATE TABLE products_138 (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    price DECIMAL(10,2),
    category VARCHAR(50)
);

-- Add unique index for CONCURRENTLY refresh
CREATE UNIQUE INDEX idx_products_138_id ON products_138(product_id);

INSERT INTO products_138 (product_name, price, category)
VALUES
  ('Laptop', 999.99, 'Electronics'),
  ('Mouse', 29.99, 'Electronics'),
  ('Desk', 299.99, 'Furniture');

CREATE MATERIALIZED VIEW mv_products_138 AS
SELECT * FROM products_138;

-- Update base table
INSERT INTO products_138 (product_name, price, category)
VALUES
  ('Chair', 199.99, 'Furniture'),
  ('Monitor', 399.99, 'Electronics');

-- Execution: REFRESH CONCURRENTLY
-- This tests the same code path with CONCURRENTLY option
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_products_138;

-- Verify
SELECT * FROM mv_products_138 ORDER BY product_id;

-- Teardown
DROP TABLE IF EXISTS products_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_products_138 CASCADE;

-- ===== Test Case 69 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS orders_138 CASCADE;
DROP TABLE IF EXISTS customers_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_order_summary_138 CASCADE;

CREATE TABLE customers_138 (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    region VARCHAR(50)
);

CREATE TABLE orders_138 (
    order_id INT PRIMARY KEY,
    customer_id INT REFERENCES customers_138(customer_id),
    order_date DATE,
    amount DECIMAL(10,2)
);

INSERT INTO customers_138 VALUES
  (1, 'Customer A', 'North'), (2, 'Customer B', 'South');

INSERT INTO orders_138 VALUES
  (1, 1, CURRENT_DATE, 100.00), (2, 1, CURRENT_DATE, 200.00), (3, 2, CURRENT_DATE, 150.00);

CREATE MATERIALIZED VIEW mv_order_summary_138 AS
SELECT
    c.customer_name,
    c.region,
    COUNT(o.order_id) AS order_count,
    SUM(o.amount) AS total_amount
FROM customers_138 c
LEFT JOIN orders_138 o ON c.customer_id = o.customer_id
GROUP BY c.customer_name, c.region;

-- Add more orders
INSERT INTO orders_138 VALUES (4, 1, CURRENT_DATE, 300.00);

-- Execution: REFRESH complex view
REFRESH MATERIALIZED VIEW mv_order_summary_138;

-- Verify
SELECT * FROM mv_order_summary_138 ORDER BY customer_name;

-- Teardown
DROP TABLE IF EXISTS orders_138 CASCADE;
DROP TABLE IF EXISTS customers_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_order_summary_138 CASCADE;

-- ===== Test Case 70 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS sales_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_sales_138 CASCADE;

CREATE TABLE sales_138 (
    sale_id SERIAL PRIMARY KEY,
    sale_date DATE,
    product_name VARCHAR(100),
    quantity INT,
    unit_price DECIMAL(10,2)
);

CREATE MATERIALIZED VIEW mv_sales_138 AS
SELECT * FROM sales_138;

-- Execution: Multiple REFRESH operations
-- Each REFRESH triggers Lines 170, 177-180
INSERT INTO sales_138 (sale_date, product_name, quantity, unit_price)
VALUES (CURRENT_DATE, 'Product A', 10, 25.00);
REFRESH MATERIALIZED VIEW mv_sales_138;

INSERT INTO sales_138 (sale_date, product_name, quantity, unit_price)
VALUES (CURRENT_DATE, 'Product B', 5, 50.00);
REFRESH MATERIALIZED VIEW mv_sales_138;

INSERT INTO sales_138 (sale_date, product_name, quantity, unit_price)
VALUES (CURRENT_DATE, 'Product C', 20, 15.00);
REFRESH MATERIALIZED VIEW mv_sales_138;

-- Verify
SELECT COUNT(*) FROM mv_sales_138;

-- Teardown
DROP TABLE IF EXISTS sales_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_sales_138 CASCADE;

-- ===== Test Case 71 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS diverse_types_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_diverse_types_138 CASCADE;

CREATE TABLE diverse_types_138 (
    id INT PRIMARY KEY,
    bool_col BOOLEAN,
    int_col INT,
    bigint_col BIGINT,
    numeric_col NUMERIC(10,2),
    varchar_col VARCHAR(100),
    text_col TEXT,
    date_col DATE,
    timestamp_col TIMESTAMP,
    json_col JSON
);

CREATE MATERIALIZED VIEW mv_diverse_types_138 AS
SELECT * FROM diverse_types_138;

-- Insert various data types
INSERT INTO diverse_types_138 VALUES
  (1, TRUE, 100, 1000000, 99.99, 'test', 'text content', CURRENT_DATE, NOW(), '{"key": "value"}');

-- Execution: REFRESH with diverse types
REFRESH MATERIALIZED VIEW mv_diverse_types_138;

-- Verify
SELECT * FROM mv_diverse_types_138;

-- Teardown
DROP TABLE IF EXISTS diverse_types_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_diverse_types_138 CASCADE;

-- ===== Test Case 72 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS transactions_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_transaction_summary_138 CASCADE;

CREATE TABLE transactions_138 (
    transaction_id SERIAL PRIMARY KEY,
    account_id INT,
    transaction_type VARCHAR(20),
    amount DECIMAL(10,2),
    transaction_date DATE
);

INSERT INTO transactions_138 VALUES
  (1, 101, 'DEPOSIT', 1000.00, CURRENT_DATE),
  (2, 102, 'WITHDRAWAL', 500.00, CURRENT_DATE),
  (3, 101, 'WITHDRAWAL', 200.00, CURRENT_DATE);

CREATE MATERIALIZED VIEW mv_transaction_summary_138 AS
SELECT
    account_id,
    transaction_type,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount,
    AVG(amount) AS avg_amount
FROM transactions_138
GROUP BY account_id, transaction_type;

-- Add new transaction
INSERT INTO transactions_138 VALUES (4, 103, 'DEPOSIT', 1500.00, CURRENT_DATE);

-- Execution: REFRESH aggregated view
REFRESH MATERIALIZED VIEW mv_transaction_summary_138;

-- Verify
SELECT * FROM mv_transaction_summary_138 ORDER BY account_id, transaction_type;

-- Teardown
DROP TABLE IF EXISTS transactions_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_transaction_summary_138 CASCADE;

-- ===== Test Case 73 (commit 138) =====
-- Setup
DROP TABLE IF EXISTS employees_138 CASCADE;
DROP TABLE IF EXISTS departments_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_employee_details_138 CASCADE;

CREATE TABLE departments_138 (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(50),
    budget DECIMAL(12,2)
);

CREATE TABLE employees_138 (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    dept_id INT REFERENCES departments_138(dept_id),
    salary DECIMAL(10,2),
    hire_date DATE
);

INSERT INTO departments_138 VALUES
  (1, 'Engineering', 500000.00), (2, 'Sales', 300000.00);

INSERT INTO employees_138 VALUES
  (1, 'John Doe', 1, 75000.00, '2020-01-15'),
  (2, 'Jane Smith', 1, 80000.00, '2019-03-20'),
  (3, 'Bob Johnson', 2, 60000.00, '2021-07-01');

CREATE MATERIALIZED VIEW mv_employee_details_138 AS
SELECT
    e.emp_id,
    e.emp_name,
    e.salary,
    d.dept_name,
    d.budget,
    (SELECT COUNT(*) FROM employees_138 WHERE dept_id = e.dept_id) AS dept_count
FROM employees_138 e
JOIN departments_138 d ON e.dept_id = d.dept_id;

-- Add new employee
INSERT INTO employees_138 VALUES (4, 'Alice Brown', 1, 70000.00, '2022-02-15');

-- Execution: REFRESH with JOIN and subquery
REFRESH MATERIALIZED VIEW mv_employee_details_138;

-- Verify
SELECT * FROM mv_employee_details_138 ORDER BY emp_id;

-- Teardown
DROP TABLE IF EXISTS employees_138 CASCADE;
DROP TABLE IF EXISTS departments_138 CASCADE;
DROP MATERIALIZED VIEW IF EXISTS mv_employee_details_138 CASCADE;

-- ===== Test Case 74 (commit 139) =====
-- Setup
DROP TABLE IF EXISTS test_alter_normal CASCADE;
CREATE TABLE test_alter_normal (id INT, val text);

-- Execution: Alter a normal user column (attnum > 0)
ALTER TABLE test_alter_normal ALTER COLUMN val TYPE varchar(100);

-- Teardown
DROP TABLE IF EXISTS test_alter_normal CASCADE;

-- ===== Test Case 75 (commit 139) =====
-- Setup
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);

-- Execution: Alter the identity column's type
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;

-- Teardown
DROP TABLE IF EXISTS test_alter_identity CASCADE;

-- ===== Test Case 76 (commit 140) =====
CREATE TABLE t_140_lock (id INT PRIMARY KEY);
INSERT INTO t_140_lock VALUES (1);

BEGIN;
-- IndexScan triggers successful heap_fetch_extended
SELECT * FROM t_140_lock WHERE id = 1 FOR UPDATE;

SAVEPOINT sp;
UPDATE t_140_lock SET id = 2 WHERE id = 1;
ROLLBACK TO sp;

-- Triggers locking on reverted tuple
SELECT * FROM t_140_lock WHERE id = 1 FOR UPDATE;
COMMIT;

DROP TABLE t_140_lock;

-- ===== Test Case 77 (commit 140) =====
CREATE TABLE t_140_chain (id INT PRIMARY KEY, val INT, payload TEXT) WITH (fillfactor = 50);
INSERT INTO t_140_chain VALUES (1, 0, repeat('a', 100));

BEGIN;
CREATE TEMP TABLE old_tid_140 AS SELECT ctid AS tid FROM t_140_chain WHERE id = 1;
UPDATE t_140_chain SET val = 1, payload = repeat('b', 1000) WHERE id = 1;
UPDATE t_140_chain SET val = 2, payload = repeat('c', 1000) WHERE id = 1;

-- TidScan on invisible older version triggers keep_buf=false path
SELECT * FROM t_140_chain WHERE ctid = (SELECT tid FROM old_tid_140) FOR UPDATE;
COMMIT;

DROP TABLE t_140_chain, old_tid_140;

-- ===== Test Case 78 (commit 141) =====
-- Setup: parent table and partitioned child table with Foreign Key constraints
DROP TABLE IF EXISTS ri_child CASCADE;
DROP TABLE IF EXISTS ri_parent CASCADE;

CREATE TABLE ri_parent (
    p_id int PRIMARY KEY,
    info text
);

CREATE TABLE ri_child (
    c_id int,
    p_id int REFERENCES ri_parent(p_id) ON UPDATE CASCADE ON DELETE CASCADE,
    val text
) PARTITION BY RANGE (c_id);

CREATE TABLE ri_child_p1 PARTITION OF ri_child FOR VALUES FROM (1) TO (50);
CREATE TABLE ri_child_p2 PARTITION OF ri_child FOR VALUES FROM (50) TO (100);

-- 1. Insert parent data
INSERT INTO ri_parent VALUES (10, 'parent1'), (20, 'parent2');

-- 2. Insert child data (Triggers execPartition.c routing AND ri_triggers.c FK constraint validation)
INSERT INTO ri_child VALUES (5, 10, 'child_p1'), (55, 20, 'child_p2');

-- 3. Update parent key (Triggers RI cascade update trigger in ri_triggers.c)
UPDATE ri_parent SET p_id = 11 WHERE p_id = 10;

-- 4. Update child partition key (Triggers partition routing across partitions)
UPDATE ri_child SET c_id = 60 WHERE c_id = 5;

-- 5. Delete parent key (Triggers RI cascade delete trigger in ri_triggers.c)
DELETE FROM ri_parent WHERE p_id = 20;

-- Teardown
DROP TABLE ri_child CASCADE;
DROP TABLE ri_parent CASCADE;

-- ===== Test Case 79 (commit 142) =====
CREATE VIEW joint_view_142 AS
  SELECT * FROM
    (SELECT 1 AS id) AS sq,
    (VALUES (2)) AS v(val);

SELECT pg_get_viewdef('joint_view_142'::regclass);

DROP VIEW joint_view_142;

-- ===== Test Case 80 (commit 143) =====
-- Setup: Create partitioned table and partition
DROP TABLE IF EXISTS test_part_tbl CASCADE;
CREATE TABLE test_part_tbl (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_part_tbl_p1 PARTITION OF test_part_tbl FOR VALUES FROM (1) TO (100);

-- Create partitioned index (automatically propagates to child partition)
CREATE INDEX test_part_tbl_idx ON test_part_tbl (id);

-- Execution: Drop the partitioned index
-- This will call RangeVarCallbackForDropRelation, populating state->actual_relkind,
-- and then invoke find_all_inheritors on the parent table heap.
DROP INDEX test_part_tbl_idx;

-- Teardown
DROP TABLE IF EXISTS test_part_tbl CASCADE;

-- ===== Test Case 81 (commit 143) =====
-- Setup: Create a regular table
DROP TABLE IF EXISTS mismatch_table CASCADE;
CREATE TABLE mismatch_table (id INT);

-- Execution: Attempt to drop table as an index wrapped in exception block
-- This triggers the DropErrorMsgWrongType branch safely
DO $$
BEGIN
    BEGIN
        EXECUTE 'DROP INDEX mismatch_table;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error handled successfully: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS mismatch_table CASCADE;

-- ===== Test Case 82 (commit 144) =====
-- Setup: Create a simple table to ensure WAL activity
DROP TABLE IF EXISTS test_init CASCADE;
CREATE TABLE test_init (id INT);
INSERT INTO test_init VALUES (1);

-- Verify database is operational
SELECT * FROM test_init WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_init CASCADE;

-- ===== Test Case 83 (commit 144) =====
-- Note: These settings would normally require restart for full effect
-- We test the SET operation paths without actual restart

-- Show current WAL level
SHOW wal_level;

-- Test archive_mode setting (cannot be changed without restart in some cases)
SHOW archive_mode;

-- Test restore_command display
SHOW restore_command;

-- These demonstrate the code paths for reading WAL-related settings

-- ===== Test Case 84 (commit 144) =====
-- Test pg_is_in_recovery function
SELECT pg_is_in_recovery();

-- Test pg_control_checkpoint function to check WAL status
SELECT pg_control_checkpoint();

-- Test pg_control_system function for system identifier
SELECT pg_control_system();

-- These exercise the WAL recovery info gathering code paths

-- ===== Test Case 85 (commit 144) =====
-- Setup
DROP TABLE IF EXISTS wal_gen_test CASCADE;
CREATE TABLE wal_gen_test (id INT PRIMARY KEY, data TEXT);

-- Generate various WAL records
INSERT INTO wal_gen_test VALUES (1, 'insert');
UPDATE wal_gen_test SET data = 'update' WHERE id = 1;
DELETE FROM wal_gen_test WHERE id = 1;
INSERT INTO wal_gen_test VALUES (2, 'final');

-- Create index to generate WAL
CREATE INDEX idx_wal_gen ON wal_gen_test (data);

-- Teardown
DROP TABLE wal_gen_test CASCADE;

-- ===== Test Case 86 (commit 145) =====
DROP TABLE IF EXISTS v21_145_polygon CASCADE;
CREATE TABLE v21_145_polygon (id integer, p polygon);
INSERT INTO v21_145_polygon
SELECT i, polygon(circle(point(i % 40, i / 40), 1 + (i % 7)))
FROM generate_series(1, 800) AS g(i);
CREATE INDEX v21_145_polygon_gist ON v21_145_polygon USING gist (p);
ANALYZE v21_145_polygon;

SET enable_seqscan = off;
-- Correlated subquery forces index rescan with remaining tuples in the queue due to LIMIT 1
SELECT q.x,
       (SELECT id
        FROM v21_145_polygon
        ORDER BY p <-> point(q.x, q.x)
        LIMIT 1)
FROM generate_series(1, 30) AS q(x);
RESET enable_seqscan;

DROP TABLE IF EXISTS v21_145_polygon CASCADE;

-- ===== Test Case 87 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT PRIMARY KEY, val TEXT);
CREATE TABLE merge_t2 (id INT PRIMARY KEY, val TEXT);
-- Interleaved unmatched rows to force both advancing outer (<0) and advancing inner (>0)
INSERT INTO merge_t1 VALUES (1, 'outer'), (3, 'outer'), (5, 'outer'), (7, 'outer'), (9, 'outer');
INSERT INTO merge_t2 VALUES (2, 'inner'), (3, 'inner'), (4, 'inner'), (8, 'inner'), (10, 'inner');

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;

-- ===== Test Case 88 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);
INSERT INTO merge_t1 VALUES (2, 'outer'), (1, 'outer');  -- out of order
INSERT INTO merge_t2 VALUES (1, 'inner'), (2, 'inner');

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
BEGIN;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;

-- ===== Test Case 89 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);
INSERT INTO merge_t1 VALUES (1, 'outer'), (2, 'outer');
INSERT INTO merge_t2 VALUES (2, 'inner'), (1, 'inner');  -- out of order

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
BEGIN;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;

-- ===== Test Case 90 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);
INSERT INTO merge_t1 VALUES (1, 'outer'), (NULL, 'outer_null'), (2, 'outer');
INSERT INTO merge_t2 VALUES (1, 'inner'), (NULL, 'inner_null'), (2, 'inner');

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;

-- ===== Test Case 91 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;

-- ===== Test Case 92 (commit 146) =====
DROP TABLE IF EXISTS v21_146_a CASCADE;
DROP TABLE IF EXISTS v21_146_b CASCADE;
DROP OPERATOR CLASS IF EXISTS v21_146_bad_ops USING btree CASCADE;
DROP OPERATOR FAMILY IF EXISTS v21_146_bad_family USING btree CASCADE;
DROP OPERATOR IF EXISTS <# (integer, integer);
DROP OPERATOR IF EXISTS <=# (integer, integer);
DROP OPERATOR IF EXISTS =# (integer, integer);
DROP OPERATOR IF EXISTS >=# (integer, integer);
DROP OPERATOR IF EXISTS ># (integer, integer);
DROP FUNCTION IF EXISTS v21_146_cmp(integer, integer);
DROP FUNCTION IF EXISTS v21_146_lt(integer, integer);
DROP FUNCTION IF EXISTS v21_146_le(integer, integer);
DROP FUNCTION IF EXISTS v21_146_eq(integer, integer);
DROP FUNCTION IF EXISTS v21_146_ge(integer, integer);
DROP FUNCTION IF EXISTS v21_146_gt(integer, integer);
CREATE FUNCTION v21_146_cmp(integer, integer) RETURNS integer
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
BEGIN
  IF current_setting('v21.reverse', true) = 'on' THEN
    RETURN CASE WHEN $1 = $2 THEN 0 WHEN $1 < $2 THEN 1 ELSE -1 END;
  END IF;
  RETURN CASE WHEN $1 = $2 THEN 0 WHEN $1 < $2 THEN -1 ELSE 1 END;
END
$$;
CREATE FUNCTION v21_146_lt(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 < $2 $$;
CREATE FUNCTION v21_146_le(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 <= $2 $$;
CREATE FUNCTION v21_146_eq(integer, integer) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
BEGIN
  RETURN $1 = $2;
END
$$;
CREATE FUNCTION v21_146_ge(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 >= $2 $$;
CREATE FUNCTION v21_146_gt(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 > $2 $$;
CREATE OPERATOR <# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_lt);
CREATE OPERATOR <=# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_le);
CREATE OPERATOR =# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_eq, COMMUTATOR='=#', MERGES);
CREATE OPERATOR >=# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_ge);
CREATE OPERATOR ># (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_gt);
CREATE OPERATOR FAMILY v21_146_bad_family USING btree;
CREATE OPERATOR CLASS v21_146_bad_ops FOR TYPE integer USING btree FAMILY v21_146_bad_family AS
  OPERATOR 1 <#,
  OPERATOR 2 <=#,
  OPERATOR 3 =#,
  OPERATOR 4 >=#,
  OPERATOR 5 >#,
  FUNCTION 1 v21_146_cmp(integer, integer);
CREATE TABLE v21_146_a (id integer);
CREATE TABLE v21_146_b (id integer);
INSERT INTO v21_146_a SELECT i FROM generate_series(1, 100) AS g(i);
INSERT INTO v21_146_b SELECT i FROM generate_series(1, 100) AS g(i);
SET v21.reverse = 'on';
CREATE INDEX v21_146_b_bad_idx ON v21_146_b (id v21_146_bad_ops);
SET v21.reverse = 'off';
ANALYZE v21_146_a;
ANALYZE v21_146_b;
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_seqscan = off;
-- Use a DO block to prevent out-of-order merge join error from terminating evaluation
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT count(*) FROM v21_146_a AS a JOIN v21_146_b AS b ON a.id =# b.id;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected out of order error caught successfully: %', SQLERRM;
    END;
END;
$$;
RESET enable_hashjoin;
RESET enable_nestloop;
RESET enable_seqscan;
DROP TABLE IF EXISTS v21_146_a CASCADE;
DROP TABLE IF EXISTS v21_146_b CASCADE;
DROP OPERATOR CLASS IF EXISTS v21_146_bad_ops USING btree CASCADE;
DROP OPERATOR FAMILY IF EXISTS v21_146_bad_family USING btree CASCADE;
DROP OPERATOR IF EXISTS <# (integer, integer);
DROP OPERATOR IF EXISTS <=# (integer, integer);
DROP OPERATOR IF EXISTS =# (integer, integer);
DROP OPERATOR IF EXISTS >=# (integer, integer);
DROP OPERATOR IF EXISTS ># (integer, integer);
DROP FUNCTION IF EXISTS v21_146_cmp(integer, integer);
DROP FUNCTION IF EXISTS v21_146_lt(integer, integer);
DROP FUNCTION IF EXISTS v21_146_le(integer, integer);
DROP FUNCTION IF EXISTS v21_146_eq(integer, integer);
DROP FUNCTION IF EXISTS v21_146_ge(integer, integer);
DROP FUNCTION IF EXISTS v21_146_gt(integer, integer);

-- ===== Test Case 93 (commit 147) =====
CREATE TABLE test_t1 (id INT NOT NULL);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

-- Directly triggers marked_as_primary -> CacheInvalidateRelcache without column-level NOT NULL alteration
ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

DROP TABLE test_t1;

-- ===== Test Case 94 (commit 148) =====
-- Check if track_commit_timestamp is enabled
SHOW track_commit_timestamp;

-- Create test table
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

-- Create function to generate subtransactions
CREATE OR REPLACE FUNCTION generate_bulk_subxacts(num_loops integer)
RETURNS void AS $$
DECLARE
    i integer;
BEGIN
    FOR i IN 1..num_loops LOOP
        BEGIN
            INSERT INTO v21_148_stress VALUES (i);
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Execute transaction with subtransactions
BEGIN;
SELECT generate_bulk_subxacts(50);
COMMIT;

-- Verify data
SELECT count(*) FROM v21_148_stress;

-- Check commit timestamps if enabled
DO $$
BEGIN
    IF (SELECT setting FROM pg_settings WHERE name = 'track_commit_timestamp') = 'on' THEN
        RAISE NOTICE 'Commit timestamp tracking is enabled';
        SELECT count(pg_xact_commit_timestamp(xmin)) FROM v21_148_stress;
    ELSE
        RAISE NOTICE 'Commit timestamp tracking is NOT enabled (requires restart)';
    END IF;
END $$;

-- Cleanup
DROP FUNCTION IF EXISTS generate_bulk_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;

-- ===== Test Case 95 (commit 148) =====
-- Setup
DROP TABLE IF EXISTS subx_test CASCADE;
CREATE TABLE subx_test (id INT, level INT);

-- Deeply nested subtransactions
DO $$
DECLARE
    max_level INT := 10;
BEGIN
    FOR outer_loop IN 1..5 LOOP
        BEGIN
            FOR inner_level IN 1..max_level LOOP
                BEGIN
                    INSERT INTO subx_test VALUES (outer_loop * 100 + inner_level, inner_level);
                    IF inner_level % 3 = 0 THEN
                        RAISE EXCEPTION 'Simulated error at level %', inner_level;
                    END IF;
                EXCEPTION WHEN OTHERS THEN
                    -- Continue after exception
                    NULL;
                END;
            END LOOP;
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END $$;

-- Verify results
SELECT count(*), max(level) FROM subx_test;

-- Cleanup
DROP TABLE subx_test CASCADE;

-- ===== Test Case 96 (commit 148) =====
-- Setup
DROP TABLE IF EXISTS tx_cleanup_test CASCADE;
CREATE TABLE tx_cleanup_test (id INT PRIMARY KEY, status TEXT);

-- Test 1: Partial rollback with savepoints
BEGIN;
INSERT INTO tx_cleanup_test VALUES (1, 'inserted');
SAVEPOINT sp1;
UPDATE tx_cleanup_test SET status = 'updated' WHERE id = 1;
SAVEPOINT sp2;
INSERT INTO tx_cleanup_test VALUES (2, 'will_rollback');
ROLLBACK TO sp1;
COMMIT;

-- Test 2: Full rollback
BEGIN;
INSERT INTO tx_cleanup_test VALUES (3, 'rolled_back');
INSERT INTO tx_cleanup_test VALUES (4, 'also_rolled');
ROLLBACK;

-- Verify
SELECT * FROM tx_cleanup_test;
SELECT count(*) FROM tx_cleanup_test;

-- Cleanup
DROP TABLE tx_cleanup_test CASCADE;

-- ===== Test Case 97 (commit 149) =====
-- Setup: Base tables, rewrite rule, and view using the same relation type
CREATE TABLE dummy_table (id INT, val TEXT);
CREATE TABLE dst_table (col dummy_table);
CREATE RULE r1 AS ON INSERT TO dummy_table DO INSTEAD
  INSERT INTO dst_table VALUES (NEW);
CREATE VIEW v_row_compare AS
  SELECT t_a.id FROM dummy_table t_a, dummy_table t_b
  WHERE ROW(t_a) > ROW(t_b);

-- Execution: Trigger get_rule_list_toplevel via deparsing
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'r1';
SELECT pg_get_viewdef('v_row_compare'::regclass);

-- Teardown
DROP VIEW v_row_compare;
DROP TABLE dummy_table, dst_table CASCADE;

-- ===== Test Case 98 (commit 150) =====
-- Setup
DROP TABLE IF EXISTS pt_normal CASCADE;
CREATE TABLE pt_normal (a int, b text) PARTITION BY RANGE (a);
CREATE TABLE pt_normal_p1 PARTITION OF pt_normal FOR VALUES FROM (1) TO (100);

-- Execution: Alters the column. Since pt_normal has no storage, this calls find_composite_type_dependencies() cleanly without errors.
ALTER TABLE pt_normal ALTER COLUMN b TYPE varchar(100);

-- Teardown
DROP TABLE pt_normal CASCADE;

-- ===== Test Case 99 (commit 150) =====
-- Setup
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

CREATE TABLE pt_dep_parent (id int, val text) PARTITION BY RANGE (id);
CREATE TABLE pt_dep_child (x pt_dep_parent); -- Column x directly uses the partitioned table's rowtype!

-- Execution: Attempt to alter the column. This must trigger the dependency check and throw an expected block error.
ALTER TABLE pt_dep_parent ALTER COLUMN val TYPE varchar(100);

-- Teardown
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

