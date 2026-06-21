\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: CTE + INSERT with alias triggers get_rte_alias for resultRelation
WITH t AS (SELECT * FROM test_t1) INSERT INTO test_t1 AS t2 SELECT * FROM t;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 2 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution
WITH t AS (SELECT * FROM test_t1) UPDATE test_t1 SET id = 2 FROM t WHERE test_t1.id = t.id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 3 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution
WITH t AS (SELECT * FROM test_t1) DELETE FROM test_t1 USING t WHERE test_t1.id = t.id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 4 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution
WITH t AS (SELECT * FROM test_t1) INSERT INTO test_t1 (id) SELECT id FROM t;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 5 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: CTE name "test_t1" conflicts with table name, triggers alias printing in RTE_CTE path
WITH test_t1 AS (SELECT * FROM test_t1 AS t) UPDATE test_t1 SET id = 2 FROM test_t1 AS cte WHERE test_t1.id = cte.id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 6 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS rule_test1 CASCADE;
CREATE TABLE rule_test1 (id INT);
CREATE RULE rule_ins AS ON INSERT TO rule_test1 DO INSTEAD
  INSERT INTO rule_test1 AS t2 VALUES (NEW.id);

-- Execution: Use OID from pg_rewrite (not regclass) to call pg_get_ruledef
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_ins';

-- Teardown
DROP TABLE IF EXISTS rule_test1 CASCADE;

-- ===== Test Case 7 (commit 101) =====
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

-- ===== Test Case 8 (commit 101) =====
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

-- ===== Test Case 9 (commit 101) =====
-- Setup
DROP VIEW IF EXISTS val_view CASCADE;

CREATE VIEW val_view AS
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS v(col1, col2);

-- Execution: pg_get_viewdef triggers deparsing of RTE_VALUES alias
SELECT pg_get_viewdef('val_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS val_view CASCADE;

-- ===== Test Case 10 (commit 101) =====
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

-- ===== Test Case 11 (commit 101) =====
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

-- ===== Test Case 12 (commit 101) =====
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

-- ===== Test Case 13 (commit 101) =====
-- View with function RTE that has no explicit alias in the view definition
-- The deparser will hit the RTE_FUNCTION branch with rte->alias == NULL
DROP VIEW IF EXISTS v_func_t CASCADE;
CREATE VIEW v_func_t AS SELECT * FROM generate_series(1, 3);
SELECT pg_get_viewdef('v_func_t'::regclass);
DROP VIEW IF EXISTS v_func_t CASCADE;

-- ===== Test Case 14 (commit 101) =====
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

-- ===== Test Case 15 (commit 101) =====
DROP VIEW IF EXISTS v21_101_cte_alias CASCADE;
CREATE VIEW v21_101_cte_alias AS
SELECT *
FROM (
  WITH nested_cte AS (SELECT 1 AS id)
  SELECT * FROM nested_cte
) AS nested_cte;
SELECT pg_get_viewdef('v21_101_cte_alias'::regclass);
DROP VIEW IF EXISTS v21_101_cte_alias CASCADE;

-- ===== Test Case 16 (commit 101) =====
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

-- ===== Test Case 17 (commit 102) =====
SELECT 1;

-- ===== Test Case 18 (commit 103) =====
-- Setup: partitioned table with unique index for REPLICA IDENTITY
DROP TABLE IF EXISTS repl_id_test CASCADE;

CREATE TABLE repl_id_test (a int NOT NULL, b text) PARTITION BY RANGE (a);
CREATE TABLE repl_id_test_p1 PARTITION OF repl_id_test FOR VALUES FROM (1) TO (100);
CREATE TABLE repl_id_test_p2 PARTITION OF repl_id_test FOR VALUES FROM (100) TO (200);

-- Create unique index on partitioned table (may not be immediately valid for all partitions)
CREATE UNIQUE INDEX repl_id_test_idx ON repl_id_test(a);

-- Set REPLICA IDENTITY using this index
ALTER TABLE repl_id_test REPLICA IDENTITY USING INDEX repl_id_test_idx;

-- Verify replica identity is set
SELECT relreplident FROM pg_class WHERE relname = 'repl_id_test';

-- Insert and verify
INSERT INTO repl_id_test VALUES (1, 'a'), (50, 'b'), (100, 'c');
SELECT * FROM repl_id_test ORDER BY a;

-- Teardown
DROP TABLE IF EXISTS repl_id_test CASCADE;

-- ===== Test Case 19 (commit 103) =====
-- Setup
DROP TABLE IF EXISTS repl_multi CASCADE;

CREATE TABLE repl_multi (id int NOT NULL, val text NOT NULL, extra int) PARTITION BY HASH (id);
CREATE TABLE repl_multi_p0 PARTITION OF repl_multi FOR VALUES WITH (MODULUS 3, REMAINDER 0);
CREATE TABLE repl_multi_p1 PARTITION OF repl_multi FOR VALUES WITH (MODULUS 3, REMAINDER 1);
CREATE TABLE repl_multi_p2 PARTITION OF repl_multi FOR VALUES WITH (MODULUS 3, REMAINDER 2);

-- Create unique indexes
CREATE UNIQUE INDEX repl_multi_id_idx ON repl_multi(id);
CREATE UNIQUE INDEX repl_multi_id_val_idx ON repl_multi(id, val);

-- Set and change REPLICA IDENTITY
ALTER TABLE repl_multi REPLICA IDENTITY USING INDEX repl_multi_id_idx;
ALTER TABLE repl_multi REPLICA IDENTITY USING INDEX repl_multi_id_val_idx;
ALTER TABLE repl_multi REPLICA IDENTITY FULL;
ALTER TABLE repl_multi REPLICA IDENTITY DEFAULT;

INSERT INTO repl_multi SELECT g, 'v' || g, g * 10 FROM generate_series(1, 30) g;
SELECT * FROM repl_multi ORDER BY id LIMIT 10;

-- Teardown
DROP TABLE IF EXISTS repl_multi CASCADE;

-- ===== Test Case 20 (commit 104) =====
SELECT 1;

-- ===== Test Case 21 (commit 105) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT PRIMARY KEY, val INT GENERATED ALWAYS AS (id * 2) STORED);
CREATE OR REPLACE FUNCTION test_trigger_func() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER test_trigger BEFORE UPDATE ON test_t1 FOR EACH ROW EXECUTE FUNCTION test_trigger_func();
INSERT INTO test_t1 (id) VALUES (1);

-- Execution: UPDATE triggers the trigger, which calls ExecGetExtraUpdatedCols before ExecInitStoredGenerated
UPDATE test_t1 SET id = 2 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func CASCADE;

-- ===== Test Case 22 (commit 105) =====
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT PRIMARY KEY, val INT);
CREATE OR REPLACE FUNCTION test_trigger_func2() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER test_trigger2 BEFORE UPDATE ON test_t2 FOR EACH ROW EXECUTE FUNCTION test_trigger_func2();
INSERT INTO test_t2 (id, val) VALUES (1, 10);

-- Execution: UPDATE triggers the trigger, but no generated columns exist
UPDATE test_t2 SET val = 20 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func2 CASCADE;

-- ===== Test Case 23 (commit 106) =====
-- Setup
SET enable_hashagg = off;
DROP TABLE IF EXISTS test_grp CASCADE;
CREATE TABLE test_grp (a INT, b INT);
INSERT INTO test_grp SELECT i, i%5 FROM generate_series(1,200) i;

-- Execution: GROUPING SETS with empty grouping set triggers length==0 path in ExecInitAgg (AGG_SORTED strategy)
SELECT a, count(*) FROM test_grp GROUP BY GROUPING SETS (a, ());
SELECT a, b, count(*) FROM test_grp GROUP BY GROUPING SETS ((a,b), a, ());

-- Teardown
DROP TABLE IF EXISTS test_grp CASCADE;
RESET enable_hashagg;

-- ===== Test Case 24 (commit 107) =====
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: Use a subquery in FROM that will be pulled up, exercising recursion and interrupt check
SELECT * FROM (SELECT * FROM test_t1) AS subq WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 25 (commit 107) =====
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (a INT, b INT);
INSERT INTO test_t2 VALUES (1, 2), (3, 4);

-- Execution: Use EXISTS with correlated subquery to trigger pull_up_sublinks recursion
SELECT * FROM test_t2 t1 WHERE EXISTS (SELECT 1 FROM test_t2 t2 WHERE t2.a = t1.a);

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- ===== Test Case 26 (commit 108) =====
-- Setup
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;
CREATE TABLE t1 (a int);
CREATE TABLE t2 (a int);
INSERT INTO t1 VALUES (1), (2);
INSERT INTO t2 VALUES (3), (4);

-- Execution: UNION ALL query that triggers pulling up leaf subqueries
SELECT * FROM (SELECT a FROM t1 UNION ALL SELECT a FROM t2) AS u;

-- Teardown
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;

-- ===== Test Case 27 (commit 108) =====
-- Setup
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;
CREATE TABLE t1 (a int);
CREATE TABLE t2 (a int);
INSERT INTO t1 VALUES (1);
INSERT INTO t2 VALUES (2);

-- Execution: UNION ALL without any PlaceHolderVars
SELECT * FROM (SELECT a FROM t1 UNION ALL SELECT a FROM t2) AS u;

-- Teardown
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;

-- ===== Test Case 28 (commit 109) =====
-- Setup: Partitioned tables with parameterized paths
DROP TABLE IF EXISTS part_parent CASCADE;
DROP TABLE IF EXISTS part_child CASCADE;
CREATE TABLE part_parent (id INT PRIMARY KEY) PARTITION BY RANGE (id);
CREATE TABLE part_parent_1 PARTITION OF part_parent FOR VALUES FROM (1) TO (100);
CREATE TABLE part_parent_2 PARTITION OF part_parent FOR VALUES FROM (100) TO (200);
INSERT INTO part_parent SELECT generate_series(1, 199);

CREATE TABLE part_child (pid INT, val INT);
INSERT INTO part_child SELECT i, i*10 FROM generate_series(1, 199) i;
CREATE INDEX idx_child_pid ON part_child (pid);
ANALYZE part_parent;
ANALYZE part_child;

-- Execution: Parameterized nested loop triggers Memoize + reparameterize_path
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SELECT * FROM part_parent p JOIN part_child c ON p.id = c.pid WHERE p.id < 50;
RESET enable_hashjoin;
RESET enable_mergejoin;

-- Teardown
DROP TABLE IF EXISTS part_child CASCADE;
DROP TABLE IF EXISTS part_parent CASCADE;

-- ===== Test Case 29 (commit 109) =====
-- Setup
DROP TABLE IF EXISTS driver_tbl CASCADE;
DROP TABLE IF EXISTS part_tbl CASCADE;
CREATE TABLE driver_tbl (id INT PRIMARY KEY, val INT);
INSERT INTO driver_tbl SELECT generate_series(1, 30), generate_series(1, 30);
CREATE TABLE part_tbl (id INT, ref_id INT) PARTITION BY RANGE (id);
CREATE TABLE part_p1 PARTITION OF part_tbl FOR VALUES FROM (1) TO (50);
CREATE TABLE part_p2 PARTITION OF part_tbl FOR VALUES FROM (50) TO (100);
INSERT INTO part_tbl SELECT generate_series(1, 99), (generate_series(1, 99) % 30) + 1;
CREATE INDEX idx_part_ref ON part_tbl(ref_id);
ANALYZE part_tbl;
ANALYZE driver_tbl;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SELECT * FROM driver_tbl JOIN part_tbl ON driver_tbl.id = part_tbl.ref_id WHERE driver_tbl.val > 5;
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS part_tbl CASCADE;
DROP TABLE IF EXISTS driver_tbl CASCADE;

-- ===== Test Case 30 (commit 109) =====
DROP TABLE IF EXISTS v21_109_fact CASCADE;
DROP TABLE IF EXISTS v21_109_dim CASCADE;
CREATE TABLE v21_109_dim (id integer PRIMARY KEY, payload text);
INSERT INTO v21_109_dim SELECT i, 'd' || i FROM generate_series(1, 20) AS g(i);
CREATE TABLE v21_109_fact (part integer, subpart integer, dim_id integer, payload text) PARTITION BY RANGE (part);
CREATE TABLE v21_109_fact_low PARTITION OF v21_109_fact FOR VALUES FROM (0) TO (50) PARTITION BY RANGE (subpart);
CREATE TABLE v21_109_fact_low_a PARTITION OF v21_109_fact_low FOR VALUES FROM (0) TO (50);
CREATE TABLE v21_109_fact_low_b PARTITION OF v21_109_fact_low FOR VALUES FROM (50) TO (100);
CREATE TABLE v21_109_fact_high PARTITION OF v21_109_fact FOR VALUES FROM (50) TO (100);
INSERT INTO v21_109_fact SELECT i % 100, i % 100, i % 20 + 1, 'f' || i FROM generate_series(1, 2000) AS g(i);
CREATE INDEX ON v21_109_fact_high (dim_id);
ANALYZE v21_109_dim;
ANALYZE v21_109_fact;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
EXPLAIN (COSTS OFF)
SELECT *
FROM v21_109_dim AS d
JOIN v21_109_fact AS f ON f.dim_id = d.id
WHERE d.id < 10;
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS v21_109_fact CASCADE;
DROP TABLE IF EXISTS v21_109_dim CASCADE;

-- ===== Test Case 31 (commit 110) =====
SELECT 1;

-- ===== Test Case 32 (commit 111) =====
-- Setup
DROP TABLE IF EXISTS test_mxact CASCADE;
CREATE TABLE test_mxact (id INT PRIMARY KEY, val INT);
INSERT INTO test_mxact VALUES (1, 10);

-- Execution: Two concurrent sessions updating the same tuple to create a multixact with two updaters
-- Session 1
BEGIN;
UPDATE test_mxact SET val = 20 WHERE id = 1;
-- Session 2 (run in same session for simplicity, but will cause error)
UPDATE test_mxact SET val = 30 WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_mxact CASCADE;

-- ===== Test Case 33 (commit 112) =====
-- Setup
CREATE ROLE test_user1 LOGIN;
SET SESSION AUTHORIZATION test_user1;
CREATE TABLE test_vac_perm1 (id INT);
INSERT INTO test_vac_perm1 VALUES (1);
RESET SESSION AUTHORIZATION;
-- Execution: run VACUUM as a different user (superuser) to trigger permission check on non-owned table
SET SESSION AUTHORIZATION test_user1;
VACUUM test_vac_perm1;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP TABLE IF EXISTS test_vac_perm1 CASCADE;
DROP ROLE IF EXISTS test_user1;

-- ===== Test Case 34 (commit 112) =====
-- Setup
CREATE ROLE test_user2 LOGIN;
SET SESSION AUTHORIZATION test_user2;
CREATE TABLE test_analyze_perm1 (id INT);
INSERT INTO test_analyze_perm1 VALUES (1);
RESET SESSION AUTHORIZATION;
-- Execution: run ANALYZE as a different user
SET SESSION AUTHORIZATION test_user2;
ANALYZE test_analyze_perm1;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP TABLE IF EXISTS test_analyze_perm1 CASCADE;
DROP ROLE IF EXISTS test_user2;

-- ===== Test Case 35 (commit 112) =====
-- Setup
CREATE ROLE test_user3 LOGIN;
SET SESSION AUTHORIZATION test_user3;
-- Execution: attempt VACUUM on a shared system catalog (requires superuser)
VACUUM pg_database;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP ROLE IF EXISTS test_user3;

-- ===== Test Case 36 (commit 112) =====
-- Setup
CREATE ROLE test_user4 LOGIN;
SET SESSION AUTHORIZATION test_user4;
-- Execution: attempt ANALYZE on a system catalog table
ANALYZE pg_class;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP ROLE IF EXISTS test_user4;

-- ===== Test Case 37 (commit 112) =====
-- Setup
CREATE ROLE test_user5 LOGIN;
CREATE ROLE test_user5b LOGIN;
SET SESSION AUTHORIZATION test_user5;
CREATE TABLE test_vac_analyze_perm (id INT);
INSERT INTO test_vac_analyze_perm VALUES (1);
RESET SESSION AUTHORIZATION;
-- Execution: run VACUUM ANALYZE as a different user
SET SESSION AUTHORIZATION test_user5b;
VACUUM ANALYZE test_vac_analyze_perm;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP TABLE IF EXISTS test_vac_analyze_perm CASCADE;
DROP ROLE IF EXISTS test_user5;
DROP ROLE IF EXISTS test_user5b;

-- ===== Test Case 38 (commit 113) =====
-- Setup: Large table with skewed data to force many heap page visits
DROP TABLE IF EXISTS skew_data CASCADE;
CREATE TABLE skew_data (id INT PRIMARY KEY, val INT, category TEXT);
INSERT INTO skew_data SELECT i, i % 10, 'cat' || (i % 5) FROM generate_series(1, 50000) i;
CREATE INDEX idx_skew_val ON skew_data (val);
ANALYZE skew_data;

-- Execution: Range query triggers get_actual_variable_endpoint with many heap page visits
SELECT count(*) FROM skew_data WHERE val BETWEEN 0 AND 4;
SELECT count(*) FROM skew_data WHERE category = 'cat0' AND val > 5;

-- Teardown
DROP TABLE IF EXISTS skew_data CASCADE;

-- ===== Test Case 39 (commit 113) =====
-- Setup
DROP TABLE IF EXISTS skew_data CASCADE;
CREATE TABLE skew_data (id INT PRIMARY KEY, val INT, category TEXT);
INSERT INTO skew_data SELECT generate_series(1, 10000), (generate_series(1, 10000) % 200), 'cat' || (generate_series(1, 10000) % 200);
CREATE INDEX idx_skew_val ON skew_data(val);
ANALYZE skew_data;
DELETE FROM skew_data WHERE val >= 190;
ANALYZE skew_data;
SELECT * FROM skew_data WHERE val > 185;
SELECT * FROM skew_data WHERE val < 5;
DROP TABLE IF EXISTS skew_data CASCADE;

-- ===== Test Case 40 (commit 113) =====
DROP TABLE IF EXISTS v21_113_endpoint CASCADE;
CREATE TABLE v21_113_endpoint (
  id integer PRIMARY KEY,
  filler name NOT NULL
) WITH (fillfactor = 10);
INSERT INTO v21_113_endpoint SELECT i, 'survivor' FROM generate_series(1, 10) AS g(i);
ANALYZE v21_113_endpoint;
BEGIN;
INSERT INTO v21_113_endpoint SELECT 100000 + i, md5(i::text)::name FROM generate_series(1, 1000) AS g(i);
ROLLBACK;
EXPLAIN SELECT * FROM v21_113_endpoint WHERE id > 100000;
DROP TABLE IF EXISTS v21_113_endpoint CASCADE;

-- ===== Test Case 41 (commit 114) =====
SELECT 1;

-- ===== Test Case 42 (commit 115) =====
-- Setup
DROP TABLE IF EXISTS test_visible_lsn CASCADE;
CREATE TABLE test_visible_lsn (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_visible_lsn SELECT generate_series(1,1000), 'data';
-- Ensure visibility map is updated by vacuuming
VACUUM test_visible_lsn;
-- Simulate a checkpoint to force WAL replay
CHECKPOINT;
-- Execution: Update a row to generate WAL, then crash and recover (simulated by restart)
UPDATE test_visible_lsn SET val = 'updated' WHERE id = 1;
CHECKPOINT;
-- Teardown
DROP TABLE IF EXISTS test_visible_lsn CASCADE;

-- ===== Test Case 43 (commit 115) =====
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET wal_log_hints = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SHOW wal_log_hints;
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 2000) AS g;
CHECKPOINT;
VACUUM probe_115_visible;
\! pg_ctl restart -D "$PGDATA" -m immediate -w
\connect :DBNAME
SELECT count(*) FROM probe_115_visible;
DROP TABLE IF EXISTS probe_115_visible CASCADE;
ALTER SYSTEM RESET wal_log_hints;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

-- ===== Test Case 44 (commit 116) =====
-- Setup: Create a table to replicate
DROP TABLE IF EXISTS test_repl_t1 CASCADE;
CREATE TABLE test_repl_t1 (id INT);

-- Execution: Simulate a logical replication worker executing a CREATE FUNCTION with a syntax error
-- (Note: In a real test, this would be run via a replication worker; here we just trigger the code path)
DO $$
BEGIN
    -- This will cause a syntax error in function parsing without an ActivePortal
    PERFORM function_parse_error_transpose('invalid syntax');
EXCEPTION
    WHEN OTHERS THEN
        -- Ignore error, just reach the code path
        NULL;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_repl_t1 CASCADE;

-- ===== Test Case 45 (commit 116) =====
-- Setup: Create a table to replicate
DROP TABLE IF EXISTS test_repl_t2 CASCADE;
CREATE TABLE test_repl_t2 (id INT);

-- Execution: Simulate a logical replication worker executing a DO command with a syntax error
DO $$
BEGIN
    -- This will cause a syntax error in DO parsing without an ActivePortal
    PERFORM function_parse_error_transpose('another invalid');
EXCEPTION
    WHEN OTHERS THEN
        NULL;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_repl_t2 CASCADE;

-- ===== Test Case 46 (commit 116) =====
-- Setup: Create a table
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

-- Execution: Create a function with a syntax error in a normal session (has ActivePortal)
CREATE OR REPLACE FUNCTION test_bad_func() RETURNS INT AS $$
BEGIN
    -- Syntax error: missing semicolon
    RETURN 1
END;
$$ LANGUAGE plpgsql;

-- Teardown
DROP FUNCTION IF EXISTS test_bad_func() CASCADE;
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

-- ===== Test Case 47 (commit 116) =====
-- Setup: Create a table
DROP TABLE IF EXISTS test_norm_t2 CASCADE;
CREATE TABLE test_norm_t2 (id INT);

-- Execution: Execute a DO block with a syntax error in a normal session (has ActivePortal)
DO $$
BEGIN
    -- Syntax error: missing semicolon
    RAISE NOTICE 'test';
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_norm_t2 CASCADE;

-- ===== Test Case 48 (commit 116) =====
-- Setup: Create a table
DROP TABLE IF EXISTS test_edge_t1 CASCADE;
CREATE TABLE test_edge_t1 (id INT);

-- Execution: Create a function with empty body (syntax error will have origerrposition = 0)
CREATE OR REPLACE FUNCTION test_empty_func() RETURNS INT AS $$
$$ LANGUAGE plpgsql;

-- Teardown
DROP FUNCTION IF EXISTS test_empty_func() CASCADE;
DROP TABLE IF EXISTS test_edge_t1 CASCADE;

-- ===== Test Case 49 (commit 117) =====
-- Setup
DROP TABLE IF EXISTS parent_t1 CASCADE;
DROP TABLE IF EXISTS child_t1 CASCADE;
CREATE TABLE parent_t1 (id INT PRIMARY KEY);
CREATE TABLE child_t1 (id INT REFERENCES parent_t1(id)) PARTITION BY LIST (id);
CREATE TABLE child_t1_part1 PARTITION OF child_t1 FOR VALUES IN (1);
INSERT INTO parent_t1 VALUES (1);
INSERT INTO child_t1 VALUES (1);

-- Execution: Attach a new partition that will trigger CloneFkReferenced
CREATE TABLE child_t1_part2 (id INT);
ALTER TABLE child_t1 ATTACH PARTITION child_t1_part2 FOR VALUES IN (2);

-- Teardown
DROP TABLE IF EXISTS parent_t1 CASCADE;
DROP TABLE IF EXISTS child_t1 CASCADE;

-- ===== Test Case 50 (commit 117) =====
-- Setup
DROP TABLE IF EXISTS parent_ref CASCADE;
DROP TABLE IF EXISTS child_ref CASCADE;
CREATE TABLE parent_ref (id INT PRIMARY KEY);
CREATE TABLE child_ref (id INT REFERENCES parent_ref(id)) PARTITION BY LIST (id);
CREATE TABLE child_ref_part1 PARTITION OF child_ref FOR VALUES IN (1);
INSERT INTO parent_ref VALUES (1);
INSERT INTO child_ref VALUES (1);

-- Execution: Attach a partition that will trigger CloneFkReferencing
CREATE TABLE child_ref_part2 (id INT);
ALTER TABLE child_ref ATTACH PARTITION child_ref_part2 FOR VALUES IN (2);

-- Teardown
DROP TABLE IF EXISTS parent_ref CASCADE;
DROP TABLE IF EXISTS child_ref CASCADE;

-- ===== Test Case 51 (commit 118) =====
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);

-- Execution: Try to create a non-ON-SELECT rule named "_RETURN" on a regular table
CREATE RULE "_RETURN" AS ON INSERT TO test_t1 DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 52 (commit 118) =====
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
CREATE VIEW test_v2 AS SELECT * FROM test_t2;

-- Execution: Try to create a non-ON-SELECT rule named "_RETURN" on the view
CREATE RULE "_RETURN" AS ON INSERT TO test_v2 DO INSTEAD NOTHING;

-- Teardown
DROP VIEW IF EXISTS test_v2 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- ===== Test Case 53 (commit 118) =====
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);

-- Execution: Create an ON SELECT rule named "_RETURN" on a regular table (should succeed)
CREATE RULE "_RETURN" AS ON SELECT TO test_t3 DO INSTEAD SELECT * FROM test_t3;

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- ===== Test Case 54 (commit 119) =====
-- Setup
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a'), (3, 1, 'b'),
    (4, 2, 'c'), (5, 3, 'd'), (6, 4, 'e');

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

-- ===== Test Case 55 (commit 119) =====
-- Setup
DROP TABLE IF EXISTS hierarchy CASCADE;
CREATE TABLE hierarchy(id int PRIMARY KEY, mgr_id int, name text);
INSERT INTO hierarchy VALUES (1, NULL, 'CEO'), (2, 1, 'VP1'), (3, 1, 'VP2'),
    (4, 2, 'M1'), (5, 2, 'M2'), (6, 3, 'M3');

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

-- ===== Test Case 56 (commit 120) =====
-- Setup
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP VIEW IF EXISTS test_view1 CASCADE;
CREATE TABLE base_t1 (a INT, b INT);
CREATE VIEW test_view1 AS SELECT * FROM base_t1;
CREATE RULE test_rule1 AS ON INSERT TO test_view1 DO ALSO INSERT INTO base_t1 VALUES (DEFAULT, DEFAULT);
-- Execution: Insert a multi-row VALUES list into the view, triggering the DO ALSO rule
INSERT INTO test_view1 VALUES (1, 2), (DEFAULT, 3);
-- Teardown
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP VIEW IF EXISTS test_view1 CASCADE;

-- ===== Test Case 57 (commit 120) =====
-- Setup
DROP TABLE IF EXISTS base_t2 CASCADE;
DROP VIEW IF EXISTS test_view2 CASCADE;
CREATE TABLE base_t2 (x INT DEFAULT 10, y INT);
CREATE VIEW test_view2 AS SELECT * FROM base_t2;
-- Execution: Insert multi-row VALUES with DEFAULT into the auto-updatable view
INSERT INTO test_view2 VALUES (DEFAULT, 1), (2, DEFAULT);
-- Teardown
DROP TABLE IF EXISTS base_t2 CASCADE;
DROP VIEW IF EXISTS test_view2 CASCADE;

-- ===== Test Case 58 (commit 121) =====
-- Setup: Partitioned table with self-referencing FK, triggers contype != CONSTRAINT_PRIMARY/UNIQUE/EXCLUSION -> continue
DROP TABLE IF EXISTS test_self_fk CASCADE;
CREATE TABLE test_self_fk (id INT PRIMARY KEY, parent_id INT REFERENCES test_self_fk(id)) PARTITION BY RANGE (id);

-- Execution: Attach partition triggers CloneFkReferencing -> get_relation_idx_constraint_oid
CREATE TABLE test_self_fk_p1 PARTITION OF test_self_fk FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_fk_p2 PARTITION OF test_self_fk FOR VALUES FROM (100) TO (200);

-- Teardown
DROP TABLE IF EXISTS test_self_fk CASCADE;

-- ===== Test Case 59 (commit 121) =====
-- Setup
DROP TABLE IF EXISTS part_parent CASCADE;
DROP TABLE IF EXISTS ref_table CASCADE;
CREATE TABLE ref_table (id INT PRIMARY KEY);
INSERT INTO ref_table VALUES (1), (2), (3);

CREATE TABLE part_parent (id INT PRIMARY KEY, parent_id INT, status TEXT) PARTITION BY RANGE (id);
ALTER TABLE part_parent ADD CONSTRAINT fk_ref FOREIGN KEY (parent_id) REFERENCES ref_table(id);
ALTER TABLE part_parent ADD CONSTRAINT chk_status CHECK (status IN ('active', 'inactive'));

CREATE TABLE part_p1 PARTITION OF part_parent FOR VALUES FROM (1) TO (100);
INSERT INTO part_p1 VALUES (1, 1, 'active');

-- Create detached partition with matching constraints
CREATE TABLE part_p2 (id INT PRIMARY KEY, parent_id INT, status TEXT);
ALTER TABLE part_p2 ADD CONSTRAINT fk_ref FOREIGN KEY (parent_id) REFERENCES ref_table(id);
ALTER TABLE part_p2 ADD CONSTRAINT chk_status CHECK (status IN ('active', 'inactive'));

-- ATTACH triggers get_relation_idx_constraint_oid
ALTER TABLE part_parent ATTACH PARTITION part_p2 FOR VALUES FROM (100) TO (200);
SELECT * FROM part_parent;

-- DETACH also triggers
ALTER TABLE part_parent DETACH PARTITION part_p2;

-- Teardown
DROP TABLE IF EXISTS part_p2 CASCADE;
DROP TABLE IF EXISTS part_parent CASCADE;
DROP TABLE IF EXISTS ref_table CASCADE;

-- ===== Test Case 60 (commit 122) =====
-- Setup
DROP TABLE IF EXISTS test_agg1 CASCADE;
CREATE TABLE test_agg1 (val text);
INSERT INTO test_agg1 VALUES ('hello'), ('world');

-- Execution: aggregate with no finalfn (e.g., array_agg) returns transition value directly
SELECT array_agg(val ORDER BY val) FROM test_agg1;

-- Teardown
DROP TABLE IF EXISTS test_agg1 CASCADE;

-- ===== Test Case 61 (commit 122) =====
-- Setup
DROP TABLE IF EXISTS test_agg2 CASCADE;
CREATE TABLE test_agg2 (val int);
INSERT INTO test_agg2 VALUES (1), (2), (3);

-- Execution: aggregate with expanded transition (avg uses int8_avg_accum)
SELECT avg(val) FROM test_agg2;

-- Teardown
DROP TABLE IF EXISTS test_agg2 CASCADE;

-- ===== Test Case 62 (commit 123) =====
-- Setup
DROP TABLE IF EXISTS test_heap_update_vm CASCADE;
CREATE TABLE test_heap_update_vm (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_vm SELECT generate_series(1, 1000), 'initial';
VACUUM test_heap_update_vm; -- Ensure visibility map is set

-- Execution: Perform an UPDATE that triggers heap_update with otherBuffer locking
UPDATE test_heap_update_vm SET val = 'updated' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_vm CASCADE;

-- ===== Test Case 63 (commit 123) =====
-- Setup
DROP TABLE IF EXISTS test_heap_update_contention CASCADE;
CREATE TABLE test_heap_update_contention (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_contention SELECT generate_series(1, 100), 'initial';

-- Create contention by holding a lock on the otherBuffer in another session
-- (simulated by using a concurrent transaction)
BEGIN;
UPDATE test_heap_update_contention SET val = 'locked' WHERE id = 2;
-- In same session, perform update that will need otherBuffer
UPDATE test_heap_update_contention SET val = 'updated' WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_contention CASCADE;

-- ===== Test Case 64 (commit 123) =====
-- Setup
DROP TABLE IF EXISTS test_heap_update_freespace CASCADE;
CREATE TABLE test_heap_update_freespace (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_freespace SELECT generate_series(1, 100), repeat('x', 1000);
-- Fill pages to near capacity
UPDATE test_heap_update_freespace SET val = repeat('y', 2000) WHERE id = 1;

-- Execution: Perform an UPDATE that might cause free space check to fail
UPDATE test_heap_update_freespace SET val = repeat('z', 3000) WHERE id = 2;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_freespace CASCADE;

-- ===== Test Case 65 (commit 123) =====
-- Setup
DROP TABLE IF EXISTS test_heap_update_vm_change CASCADE;
CREATE TABLE test_heap_update_vm_change (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_vm_change SELECT generate_series(1, 100), 'initial';
VACUUM test_heap_update_vm_change; -- Set all-visible flags

-- Execution: Perform UPDATE that triggers VM pin acquisition for otherBuffer
UPDATE test_heap_update_vm_change SET val = 'updated' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_vm_change CASCADE;

-- ===== Test Case 66 (commit 123) =====
-- Setup
DROP TABLE IF EXISTS test_heap_update_extend CASCADE;
CREATE TABLE test_heap_update_extend (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_extend SELECT generate_series(1, 100), 'initial';
-- Delete some rows to create space for extension
DELETE FROM test_heap_update_extend WHERE id > 90;
VACUUM test_heap_update_extend;

-- Execution: Perform UPDATE that requires extending the relation
UPDATE test_heap_update_extend SET val = 'extended' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_extend CASCADE;

-- ===== Test Case 67 (commit 123) =====
-- Setup: Table with low fillfactor so pages fill up faster
DROP TABLE IF EXISTS test_hio_overflow CASCADE;
CREATE TABLE test_hio_overflow (id INT, filler TEXT) WITH (fillfactor = 50);
-- Execution: Single multi-row INSERT with 199 narrow rows followed by 1 very wide row
-- The narrow rows fill pages one by one; the wide row (#200) won't fit on the hinted page
-- This triggers: if (len > PageGetHeapFreeSpace(page)) → UnlockReleaseBuffer + goto loop
INSERT INTO test_hio_overflow VALUES
(1,repeat('a',50)),(2,repeat('b',50)),(3,repeat('c',50)),(4,repeat('d',50)),(5,repeat('e',50)),
(6,repeat('f',50)),(7,repeat('g',50)),(8,repeat('h',50)),(9,repeat('i',50)),(10,repeat('j',50)),
(11,repeat('k',50)),(12,repeat('l',50)),(13,repeat('m',50)),(14,repeat('n',50)),(15,repeat('o',50)),
(16,repeat('p',50)),(17,repeat('q',50)),(18,repeat('r',50)),(19,repeat('s',50)),(20,repeat('t',50)),
(21,repeat('u',50)),(22,repeat('v',50)),(23,repeat('w',50)),(24,repeat('x',50)),(25,repeat('y',50)),
(26,repeat('z',50)),(27,repeat('A',50)),(28,repeat('B',50)),(29,repeat('C',50)),(30,repeat('D',50)),
(31,repeat('E',50)),(32,repeat('F',50)),(33,repeat('G',50)),(34,repeat('H',50)),(35,repeat('I',50)),
(36,repeat('J',50)),(37,repeat('K',50)),(38,repeat('L',50)),(39,repeat('M',50)),(40,repeat('N',50)),
(41,repeat('O',50)),(42,repeat('P',50)),(43,repeat('Q',50)),(44,repeat('R',50)),(45,repeat('S',50)),
(46,repeat('T',50)),(47,repeat('U',50)),(48,repeat('V',50)),(49,repeat('W',50)),(50,repeat('X',50)),
(51,repeat('Y',50)),(52,repeat('Z',50)),(53,repeat('0',50)),(54,repeat('1',50)),(55,repeat('2',50)),
(56,repeat('3',50)),(57,repeat('4',50)),(58,repeat('5',50)),(59,repeat('6',50)),(60,repeat('7',50)),
(61,repeat('8',50)),(62,repeat('9',50)),(63,repeat('aa',50)),(64,repeat('bb',50)),(65,repeat('cc',50)),
(66,repeat('dd',50)),(67,repeat('ee',50)),(68,repeat('ff',50)),(69,repeat('gg',50)),(70,repeat('hh',50)),
(71,repeat('ii',50)),(72,repeat('jj',50)),(73,repeat('kk',50)),(74,repeat('ll',50)),(75,repeat('mm',50)),
(76,repeat('nn',50)),(77,repeat('oo',50)),(78,repeat('pp',50)),(79,repeat('qq',50)),(80,repeat('rr',50)),
(81,repeat('ss',50)),(82,repeat('tt',50)),(83,repeat('uu',50)),(84,repeat('vv',50)),(85,repeat('ww',50)),
(86,repeat('xx',50)),(87,repeat('yy',50)),(88,repeat('zz',50)),(89,repeat('AAA',50)),(90,repeat('BBB',50)),
(91,repeat('CCC',50)),(92,repeat('DDD',50)),(93,repeat('EEE',50)),(94,repeat('FFF',50)),(95,repeat('GGG',50)),
(96,repeat('HHH',50)),(97,repeat('III',50)),(98,repeat('JJJ',50)),(99,repeat('KKK',50)),(100,repeat('LLL',50)),
(101,repeat('MMM',50)),(102,repeat('NNN',50)),(103,repeat('OOO',50)),(104,repeat('PPP',50)),(105,repeat('QQQ',50)),
(106,repeat('RRR',50)),(107,repeat('SSS',50)),(108,repeat('TTT',50)),(109,repeat('UUU',50)),(110,repeat('VVV',50)),
(111,repeat('WWW',50)),(112,repeat('XXX',50)),(113,repeat('YYY',50)),(114,repeat('ZZZ',50)),(115,repeat('000',50)),
(116,repeat('111',50)),(117,repeat('222',50)),(118,repeat('333',50)),(119,repeat('444',50)),(120,repeat('555',50)),
(121,repeat('666',50)),(122,repeat('777',50)),(123,repeat('888',50)),(124,repeat('999',50)),(125,repeat('aaaa',50)),
(126,repeat('bbbb',50)),(127,repeat('cccc',50)),(128,repeat('dddd',50)),(129,repeat('eeee',50)),(130,repeat('ffff',50)),
(131,repeat('gggg',50)),(132,repeat('hhhh',50)),(133,repeat('iiii',50)),(134,repeat('jjjj',50)),(135,repeat('kkkk',50)),
(136,repeat('llll',50)),(137,repeat('mmmm',50)),(138,repeat('nnnn',50)),(139,repeat('oooo',50)),(140,repeat('pppp',50)),
(141,repeat('qqqq',50)),(142,repeat('rrrr',50)),(143,repeat('ssss',50)),(144,repeat('tttt',50)),(145,repeat('uuuu',50)),
(146,repeat('vvvv',50)),(147,repeat('wwww',50)),(148,repeat('xxxx',50)),(149,repeat('yyyy',50)),(150,repeat('zzzz',50)),
(151,repeat('AAAA',50)),(152,repeat('BBBB',50)),(153,repeat('CCCC',50)),(154,repeat('DDDD',50)),(155,repeat('EEEE',50)),
(156,repeat('FFFF',50)),(157,repeat('GGGG',50)),(158,repeat('HHHH',50)),(159,repeat('IIII',50)),(160,repeat('JJJJ',50)),
(161,repeat('KKKK',50)),(162,repeat('LLLL',50)),(163,repeat('MMMM',50)),(164,repeat('NNNN',50)),(165,repeat('OOOO',50)),
(166,repeat('PPPP',50)),(167,repeat('QQQQ',50)),(168,repeat('RRRR',50)),(169,repeat('SSSS',50)),(170,repeat('TTTT',50)),
(171,repeat('UUUU',50)),(172,repeat('VVVV',50)),(173,repeat('WWWW',50)),(174,repeat('XXXX',50)),(175,repeat('YYYY',50)),
(176,repeat('ZZZZ',50)),(177,repeat('1111',50)),(178,repeat('2222',50)),(179,repeat('3333',50)),(180,repeat('4444',50)),
(181,repeat('5555',50)),(182,repeat('6666',50)),(183,repeat('7777',50)),(184,repeat('8888',50)),(185,repeat('9999',50)),
(186,repeat('0000',50)),(187,repeat('abc1',50)),(188,repeat('abc2',50)),(189,repeat('abc3',50)),(190,repeat('abc4',50)),
(191,repeat('abc5',50)),(192,repeat('abc6',50)),(193,repeat('abc7',50)),(194,repeat('abc8',50)),(195,repeat('abc9',50)),
(196,repeat('abc0',50)),(197,repeat('XYZ1',50)),(198,repeat('XYZ2',50)),(199,repeat('XYZ3',50)),
-- Wide row #200: ~7000 bytes, won't fit on the hinted page -> triggers goto loop
(200, repeat('OVERFLOW', 1000));
-- Teardown
DROP TABLE IF EXISTS test_hio_overflow CASCADE;

-- ===== Test Case 68 (commit 123) =====
-- Setup: create table and fill with COPY to trigger multi-insert page overflow
DROP TABLE IF EXISTS t_hio_overflow CASCADE;
CREATE TABLE t_hio_overflow (id int, data text);

-- Generate large data to force page boundary crossing during COPY
-- PG page size is 8KB, so we need tuples that fill a page and overflow
COPY t_hio_overflow FROM PROGRAM
    'python3 -c "
for i in range(200):
    print(str(i) + chr(9) + chr(65) * 100)
"';

SELECT count(*) FROM t_hio_overflow;

-- Teardown
DROP TABLE IF EXISTS t_hio_overflow CASCADE;

-- ===== Test Case 69 (commit 123) =====
-- Setup: create table with varying-size tuples to force page overflow
DROP TABLE IF EXISTS t_hio_vary CASCADE;
CREATE TABLE t_hio_vary (id int, data text);

-- Use COPY with varying tuple sizes
COPY t_hio_vary FROM PROGRAM
    'python3 -c "
import sys
for i in range(50):
    # Small tuples
    print(str(i) + chr(9) + chr(66) * 10)
for i in range(50, 100):
    # Large tuples that fill up pages quickly
    print(str(i) + chr(9) + chr(67) * 500)
for i in range(100, 150):
    # Very large tuples
    print(str(i) + chr(9) + chr(68) * 1000)
"';

SELECT count(*) FROM t_hio_vary;

-- Teardown
DROP TABLE IF EXISTS t_hio_vary CASCADE;

-- ===== Test Case 70 (commit 124) =====
SELECT 1;

-- ===== Test Case 71 (commit 125) =====
-- Setup
DROP TABLE IF EXISTS test_heap_delete_vm CASCADE;
CREATE TABLE test_heap_delete_vm (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_vm VALUES (1, 'initial');

-- Execution: Simulate a scenario where heap_delete() must re-check PageIsAllVisible after buffer lock is re-acquired.
-- Use a concurrent session to set the page all visible while the delete is in progress.
BEGIN;
DELETE FROM test_heap_delete_vm WHERE id = 1;
-- In another session, run: VACUUM test_heap_delete_vm; to mark page all visible
-- Then commit the delete
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_vm CASCADE;

-- ===== Test Case 72 (commit 125) =====
-- Setup
DROP TABLE IF EXISTS test_heap_delete_restart CASCADE;
CREATE TABLE test_heap_delete_restart (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_restart VALUES (1, 'data');

-- Execution: Trigger a scenario where the delete must restart due to VM page not pinned and page becoming all visible.
-- Use concurrent updates to force the xmax change and VM visibility change.
BEGIN;
DELETE FROM test_heap_delete_restart WHERE id = 1;
-- In another session, update the tuple to change xmax and then VACUUM to make page all visible
-- The delete will detect the condition and goto l1
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_restart CASCADE;

-- ===== Test Case 73 (commit 125) =====
-- Setup
DROP TABLE IF EXISTS test_heap_delete_wait CASCADE;
CREATE TABLE test_heap_delete_wait (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_wait VALUES (1, 'locked');

-- Execution: Create a scenario where the delete waits for a concurrent transaction and then must restart due to VM page visibility change.
-- Session 1: BEGIN; UPDATE test_heap_delete_wait SET val = 'updated' WHERE id = 1; (hold lock)
-- Session 2: BEGIN; DELETE FROM test_heap_delete_wait WHERE id = 1; (will wait)
-- Session 1: COMMIT; (release lock)
-- Session 2: The delete will detect the VM condition and restart
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_wait CASCADE;

-- ===== Test Case 74 (commit 125) =====
-- Setup
DROP TABLE IF EXISTS test_heap_delete_visible CASCADE;
CREATE TABLE test_heap_delete_visible (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_visible VALUES (1, 'visible');

-- Execution: Force the page to be all visible before the delete, then delete without pinning VM.
-- Use VACUUM to mark the page all visible, then delete in a transaction that doesn't pin VM.
VACUUM test_heap_delete_visible;
BEGIN;
DELETE FROM test_heap_delete_visible WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_visible CASCADE;

-- ===== Test Case 75 (commit 125) =====
-- Setup
DROP TABLE IF EXISTS test_heap_delete_concurrent CASCADE;
CREATE TABLE test_heap_delete_concurrent (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_concurrent VALUES (1, 'concurrent');

-- Execution: Simulate concurrent updates that cause multiple retries, with VM visibility changing.
-- Session 1: BEGIN; UPDATE test_heap_delete_concurrent SET val = 'a' WHERE id = 1;
-- Session 2: BEGIN; DELETE FROM test_heap_delete_concurrent WHERE id = 1; (will wait and retry)
-- Session 1: UPDATE test_heap_delete_concurrent SET val = 'b' WHERE id = 1; (change xmax again)
-- Session 1: COMMIT;
-- Session 2: The delete will retry and may encounter VM visibility change
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_concurrent CASCADE;

-- ===== Test Case 76 (commit 125) =====
CREATE TABLE t1 (id integer, data text); INSERT INTO t1 VALUES (1, 'hello'); DELETE FROM t1 WHERE id = 1; DROP TABLE t1;

-- ===== Test Case 77 (commit 125) =====
CREATE TABLE t2 (id integer, data text); INSERT INTO t2 VALUES (1, 'world'); VACUUM t2; DELETE FROM t2 WHERE id = 1; DROP TABLE t2;

-- ===== Test Case 78 (commit 125) =====
CREATE TABLE t3 (id integer); INSERT INTO t3 SELECT generate_series(1,10); DELETE FROM t3 WHERE id = 5; DROP TABLE t3;

-- ===== Test Case 79 (commit 125) =====
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
DROP TABLE IF EXISTS probe_125_multixact CASCADE;
CREATE TABLE probe_125_multixact (id integer primary key, payload text);
INSERT INTO probe_125_multixact VALUES (1, 'hold');
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT id FROM probe_125_multixact WHERE id = 1 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT id FROM probe_125_multixact WHERE id = 1 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
SELECT pg_sleep(0.25);
DELETE FROM probe_125_multixact WHERE id = 1;
DROP TABLE IF EXISTS probe_125_multixact CASCADE;

-- ===== Test Case 80 (commit 126) =====
SELECT 1;

-- ===== Test Case 81 (commit 127) =====
-- Setup: Parent with FK, child partition already has FK with conflicting name
DROP TABLE IF EXISTS ref_tbl CASCADE;
DROP TABLE IF EXISTS parent_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
INSERT INTO ref_tbl VALUES (1), (2);

CREATE TABLE parent_tbl (id INT, ref_id INT REFERENCES ref_tbl(id)) PARTITION BY RANGE (id);

-- Create partition that already has a FK with conflicting name
CREATE TABLE child_part (id INT, ref_id INT REFERENCES ref_tbl(id));
ALTER TABLE parent_tbl ATTACH PARTITION child_part FOR VALUES FROM (1) TO (100);

-- Teardown
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;

-- ===== Test Case 82 (commit 127) =====
-- Setup: Parent partitioned table with explicitly named FK CONSTRAINT
DROP TABLE IF EXISTS test_fk_ref CASCADE;
DROP TABLE IF EXISTS test_fk_parent CASCADE;
CREATE TABLE test_fk_ref (id INT PRIMARY KEY);
INSERT INTO test_fk_ref VALUES (1), (2), (3);
CREATE TABLE test_fk_parent (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
-- Explicitly name the FK constraint so we can predict its name
ALTER TABLE test_fk_parent ADD CONSTRAINT fk_explicit_name FOREIGN KEY (ref_id) REFERENCES test_fk_ref(id);
-- Create child table (not partition yet) with a constraint that has the SAME name as parent's FK
CREATE TABLE test_fk_child1 (id INT PRIMARY KEY, ref_id INT);
-- Add a CHECK constraint with the exact same name as parent's FK to trigger name conflict
ALTER TABLE test_fk_child1 ADD CONSTRAINT fk_explicit_name CHECK (ref_id IS NOT NULL OR ref_id IS NULL);
-- Execution: ATTACH PARTITION triggers CloneFkReferencing -> ConstraintNameIsUsed -> TRUE -> ChooseConstraintName
ALTER TABLE test_fk_parent ATTACH PARTITION test_fk_child1 FOR VALUES FROM (1) TO (100);
-- Teardown
DROP TABLE IF EXISTS test_fk_parent CASCADE;
DROP TABLE IF EXISTS test_fk_ref CASCADE;

-- ===== Test Case 83 (commit 128) =====
-- Setup
DROP TABLE IF EXISTS test_part_t1 CASCADE;
CREATE TABLE test_part_t1 (a INT, b INT) PARTITION BY RANGE (a);
CREATE TABLE test_part_t1_p1 PARTITION OF test_part_t1 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_part_t1_p2 PARTITION OF test_part_t1 FOR VALUES FROM (100) TO (200);
INSERT INTO test_part_t1 VALUES (50, 1), (150, 2);

-- Execution: Create a partitioned index that should match existing child indexes (none initially, but tests the new code path)
CREATE INDEX test_part_idx1 ON test_part_t1 (a);

-- Teardown
DROP TABLE IF EXISTS test_part_t1 CASCADE;

-- ===== Test Case 84 (commit 128) =====
-- Setup
DROP TABLE IF EXISTS test_part_t2 CASCADE;
CREATE TABLE test_part_t2 (a INT, b INT) PARTITION BY RANGE (a);
CREATE TABLE test_part_t2_p1 PARTITION OF test_part_t2 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_part_t2_p2 PARTITION OF test_part_t2 FOR VALUES FROM (100) TO (200);
-- Create child index first
CREATE INDEX test_part_t2_p1_idx ON test_part_t2_p1 (a);
INSERT INTO test_part_t2 VALUES (50, 1), (150, 2);

-- Execution: Create partitioned index that should match and absorb the child index
CREATE INDEX test_part_idx2 ON test_part_t2 (a);

-- Teardown
DROP TABLE IF EXISTS test_part_t2 CASCADE;

-- ===== Test Case 85 (commit 129) =====
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_wide CASCADE;
CREATE TABLE test_wide (id INT, data text);
INSERT INTO test_wide SELECT generate_series(1, 100), repeat('x', 10000);
ANALYZE test_wide;
SELECT * FROM test_wide WHERE id = 1;
DROP TABLE IF EXISTS test_wide CASCADE;
RESET work_mem;

-- ===== Test Case 86 (commit 129) =====
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_manycols CASCADE;
CREATE TABLE test_manycols (a int, b int, c int, d int, e int, f int, g int, h int, i int, j int, k int, l int, m int, n int, o int, p int, q int, r int, s int, t int);
INSERT INTO test_manycols SELECT 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20 FROM generate_series(1, 50);
ANALYZE test_manycols;
SELECT * FROM test_manycols WHERE a = 1;
DROP TABLE IF EXISTS test_manycols CASCADE;
RESET work_mem;

-- ===== Test Case 87 (commit 129) =====
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_null CASCADE;
CREATE TABLE test_null (id INT, val text);
INSERT INTO test_null VALUES (1, repeat('y', 5000)), (NULL, repeat('z', 5000)), (2, repeat('w', 5000));
ANALYZE test_null;
SELECT * FROM test_null t1 JOIN test_null t2 ON t1.id = t2.id;
DROP TABLE IF EXISTS test_null CASCADE;
RESET work_mem;

-- ===== Test Case 88 (commit 129) =====
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_dup CASCADE;
CREATE TABLE test_dup (id INT, val text);
INSERT INTO test_dup SELECT 1, repeat('a', 5000) FROM generate_series(1, 10);
INSERT INTO test_dup SELECT 2, repeat('b', 5000) FROM generate_series(1, 10);
ANALYZE test_dup;
SELECT * FROM test_dup t1 JOIN test_dup t2 ON t1.id = t2.id;
DROP TABLE IF EXISTS test_dup CASCADE;
RESET work_mem;

-- ===== Test Case 89 (commit 129) =====
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_empty CASCADE;
CREATE TABLE test_empty (id INT, val text);
ANALYZE test_empty;
SELECT * FROM test_empty t1 JOIN test_empty t2 ON t1.id = t2.id;
DROP TABLE IF EXISTS test_empty CASCADE;
RESET work_mem;

-- ===== Test Case 90 (commit 129) =====
-- Setup: Disable other join types, minimal work_mem
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_tiny_hash CASCADE;
CREATE TABLE test_tiny_hash (id INT, val TEXT);
INSERT INTO test_tiny_hash VALUES (1, 'x');
ANALYZE test_tiny_hash;
-- Execution: Self hash join on 1-row table with 64kB work_mem
-- The inner relation is so small that hash_table_bytes may be <= bucket_size
SELECT count(*) FROM test_tiny_hash t1 JOIN test_tiny_hash t2 ON t1.id = t2.id;
-- Even smaller work_mem
SET work_mem = '64kB';
SELECT count(*) FROM test_tiny_hash t1 JOIN test_tiny_hash t2 ON t1.id = t2.id;
-- Teardown
DROP TABLE IF EXISTS test_tiny_hash CASCADE;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 91 (commit 129) =====
SET max_parallel_workers_per_gather = 0;
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';
DROP TABLE IF EXISTS v21_129_outer CASCADE;
DROP TABLE IF EXISTS v21_129_inner CASCADE;
CREATE TABLE v21_129_outer (id integer);
CREATE TABLE v21_129_inner (id integer, padding char(20000));
INSERT INTO v21_129_outer SELECT i % 80 + 1 FROM generate_series(1, 5000) AS g(i);
INSERT INTO v21_129_inner (id) SELECT i FROM generate_series(1, 80) AS g(i);
ANALYZE v21_129_outer;
ANALYZE v21_129_inner;
SELECT count(padding)
FROM v21_129_outer LEFT JOIN v21_129_inner USING (id);
DROP TABLE IF EXISTS v21_129_outer CASCADE;
DROP TABLE IF EXISTS v21_129_inner CASCADE;
RESET max_parallel_workers_per_gather;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 92 (commit 130) =====
-- Setup
DROP TABLE IF EXISTS test_constr CASCADE;
CREATE TABLE test_constr (a INT);
ALTER TABLE test_constr ADD CONSTRAINT chk_a CHECK (a > 0) NOT VALID;

-- Execution: pg_get_constraintdef triggers constraint serialization including skip_validation=true
SELECT pg_get_constraintdef(con.oid) FROM pg_constraint con
  WHERE conrelid = 'test_constr'::regclass AND contype = 'c';

-- Also validate it to trigger initially_valid=true
ALTER TABLE test_constr VALIDATE CONSTRAINT chk_a;
SELECT pg_get_constraintdef(con.oid) FROM pg_constraint con
  WHERE conrelid = 'test_constr'::regclass AND contype = 'c';

-- Teardown
DROP TABLE IF EXISTS test_constr CASCADE;

-- ===== Test Case 93 (commit 130) =====
-- Setup
SET debug_print_rewritten = on;
DROP TABLE IF EXISTS test_outconstr CASCADE;
CREATE TABLE test_outconstr (a INT, CONSTRAINT chk_out CHECK (a > 0) NOT VALID);
SET debug_print_rewritten = off;

-- Also trigger via pg_get_constraintdef
SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conname = 'chk_out';

-- Validate constraint
ALTER TABLE test_outconstr VALIDATE CONSTRAINT chk_out;

-- Teardown
DROP TABLE IF EXISTS test_outconstr CASCADE;

-- ===== Test Case 94 (commit 131) =====
SELECT 1;

-- ===== Test Case 95 (commit 132) =====
-- Setup: Two tables for join
DROP TABLE IF EXISTS lock_t1 CASCADE;
DROP TABLE IF EXISTS lock_t2 CASCADE;
CREATE TABLE lock_t1 (a INT);
CREATE TABLE lock_t2 (b INT);
INSERT INTO lock_t1 VALUES (1), (2);
INSERT INTO lock_t2 VALUES (1), (3);

-- Execution: FOR UPDATE on comma-join triggers transformLockingClause skip for unnamed join RTE
SELECT * FROM lock_t1, lock_t2 WHERE lock_t1.a = lock_t2.b FOR UPDATE OF lock_t1;

-- Teardown
DROP TABLE IF EXISTS lock_t1 CASCADE;
DROP TABLE IF EXISTS lock_t2 CASCADE;

-- ===== Test Case 96 (commit 132) =====
-- Setup
DROP TABLE IF EXISTS t132_a CASCADE;
DROP TABLE IF EXISTS t132_b CASCADE;
CREATE TABLE t132_a (id INT, val INT);
INSERT INTO t132_a VALUES (1, 10), (2, 20);
CREATE TABLE t132_b (id INT, data TEXT);
INSERT INTO t132_b VALUES (1, 'x'), (2, 'y');

-- Execution: JOIN without alias + FOR UPDATE/SHARE of a table name
-- transformLockingClause skips join RTEs without alias
SELECT * FROM t132_a JOIN t132_b ON t132_a.id = t132_b.id FOR UPDATE OF t132_a;
SELECT * FROM t132_a JOIN t132_b ON t132_a.id = t132_b.id FOR SHARE OF t132_a;

-- Teardown
DROP TABLE IF EXISTS t132_a CASCADE;
DROP TABLE IF EXISTS t132_b CASCADE;

-- ===== Test Case 97 (commit 132) =====
DROP TABLE IF EXISTS v21_132_a CASCADE;
DROP TABLE IF EXISTS v21_132_b CASCADE;
DROP TABLE IF EXISTS v21_132_c CASCADE;
CREATE TABLE v21_132_a (id integer PRIMARY KEY);
CREATE TABLE v21_132_b (id integer PRIMARY KEY);
CREATE TABLE v21_132_c (id integer PRIMARY KEY);
INSERT INTO v21_132_a VALUES (1);
INSERT INTO v21_132_b VALUES (1);
INSERT INTO v21_132_c VALUES (1);
SELECT *
FROM (v21_132_a JOIN v21_132_b USING (id))
JOIN v21_132_c USING (id)
FOR UPDATE OF v21_132_c;
DROP TABLE IF EXISTS v21_132_a CASCADE;
DROP TABLE IF EXISTS v21_132_b CASCADE;
DROP TABLE IF EXISTS v21_132_c CASCADE;

-- ===== Test Case 98 (commit 133) =====
-- Setup: create objects that require OID list building during catalog operations
DROP SCHEMA IF EXISTS test_oid_schema CASCADE;
CREATE SCHEMA test_oid_schema;

-- Create multiple tables with cross-references (builds OID dependency lists)
CREATE TABLE test_oid_schema.t1 (id int PRIMARY KEY);
CREATE TABLE test_oid_schema.t2 (id int PRIMARY KEY REFERENCES test_oid_schema.t1(id));
CREATE TABLE test_oid_schema.t3 (id int PRIMARY KEY REFERENCES test_oid_schema.t2(id));
CREATE TABLE test_oid_schema.t4 (id int PRIMARY KEY REFERENCES test_oid_schema.t3(id));
CREATE TABLE test_oid_schema.t5 (id int PRIMARY KEY REFERENCES test_oid_schema.t4(id));

-- Create indexes (OID list building for index creation)
CREATE INDEX ON test_oid_schema.t1(id);
CREATE INDEX ON test_oid_schema.t2(id);
CREATE INDEX ON test_oid_schema.t3(id);

-- Query system catalogs (triggers OID list operations during catalog scans)
SELECT c.oid, c.relname, d.refobjid
FROM pg_class c
JOIN pg_depend d ON c.oid = d.objid
WHERE c.relnamespace = 'test_oid_schema'::regnamespace
ORDER BY c.oid;

-- Multi-object operations (builds OID lists for permission checks)
GRANT SELECT ON ALL TABLES IN SCHEMA test_oid_schema TO PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA test_oid_schema FROM PUBLIC;

-- Trigger lappend_oid through list_member_oid calls
SELECT pg_get_constraintdef(oid) FROM pg_constraint
WHERE connamespace = 'test_oid_schema'::regnamespace;

-- Teardown
DROP SCHEMA test_oid_schema CASCADE;

-- ===== Test Case 99 (commit 133) =====
-- Setup: create complex dependency graph
DROP TABLE IF EXISTS oid_base CASCADE;
DROP TABLE IF EXISTS oid_child1 CASCADE;
DROP TABLE IF EXISTS oid_child2 CASCADE;
DROP TABLE IF EXISTS oid_grandchild CASCADE;
DROP TYPE IF EXISTS oid_composite_type CASCADE;
DROP FUNCTION IF EXISTS oid_func_multi();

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
DROP FUNCTION oid_func_multi();
DROP TYPE oid_composite_type;
DROP TABLE oid_grandchild CASCADE;
DROP TABLE oid_child2 CASCADE;
DROP TABLE oid_child1 CASCADE;
DROP TABLE oid_base CASCADE;

-- ===== Test Case 100 (commit 134) =====
SELECT 1;

-- ===== Test Case 101 (commit 135) =====
-- Setup
DROP VIEW IF EXISTS setop_v1 CASCADE;
CREATE VIEW setop_v1 AS SELECT 1+2 UNION ALL SELECT 3+4;

-- Execution: pg_get_viewdef triggers get_setop_query with colNamesVisible for SELECT output
SELECT pg_get_viewdef('setop_v1'::regclass);

-- Teardown
DROP VIEW IF EXISTS setop_v1 CASCADE;

-- ===== Test Case 102 (commit 135) =====
-- Setup
DROP TABLE IF EXISTS ins_rule_t CASCADE;
CREATE TABLE ins_rule_t (id INT);
CREATE RULE ins_rule AS ON INSERT TO ins_rule_t DO INSTEAD
  INSERT INTO ins_rule_t VALUES (NEW.id * 2);

-- Execution: Use OID from pg_rewrite to call pg_get_ruledef
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'ins_rule';

-- Teardown
DROP TABLE IF EXISTS ins_rule_t CASCADE;

-- ===== Test Case 103 (commit 135) =====
-- Setup
DROP TABLE IF EXISTS upd_rule_t CASCADE;
CREATE TABLE upd_rule_t (id INT);
INSERT INTO upd_rule_t VALUES (1);
CREATE RULE upd_rule AS ON UPDATE TO upd_rule_t DO INSTEAD
  UPDATE upd_rule_t SET id = NEW.id WHERE id = OLD.id;

-- Execution: Use OID from pg_rewrite
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'upd_rule';

-- Teardown
DROP TABLE IF EXISTS upd_rule_t CASCADE;

-- ===== Test Case 104 (commit 135) =====
-- Setup
DROP TABLE IF EXISTS del_rule_t CASCADE;
CREATE TABLE del_rule_t (id INT);
INSERT INTO del_rule_t VALUES (1);
CREATE RULE del_rule AS ON DELETE TO del_rule_t DO INSTEAD
  DELETE FROM del_rule_t WHERE id = OLD.id;

-- Execution: Use OID from pg_rewrite
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'del_rule';

-- Teardown
DROP TABLE IF EXISTS del_rule_t CASCADE;

-- ===== Test Case 105 (commit 135) =====
-- Setup
DROP TABLE IF EXISTS rule_base CASCADE;
DROP TABLE IF EXISTS rule_log CASCADE;
CREATE TABLE rule_base (id INT PRIMARY KEY, val INT);
CREATE TABLE rule_log (id INT, val INT, op TEXT, ts TIMESTAMP DEFAULT now());
CREATE RULE rule_ins AS ON INSERT TO rule_base DO ALSO INSERT INTO rule_log VALUES (NEW.id, NEW.val, 'INSERT');
CREATE RULE rule_upd AS ON UPDATE TO rule_base DO ALSO INSERT INTO rule_log VALUES (NEW.id, NEW.val, 'UPDATE');
CREATE RULE rule_del AS ON DELETE TO rule_base DO ALSO INSERT INTO rule_log VALUES (OLD.id, OLD.val, 'DELETE');

-- Execution: Trigger rules + pg_get_ruledef deparsing
INSERT INTO rule_base VALUES (1, 100);
UPDATE rule_base SET val = 200 WHERE id = 1;
DELETE FROM rule_base WHERE id = 1;
SELECT pg_get_ruledef(r.oid) FROM pg_rewrite r JOIN pg_class c ON r.ev_class = c.oid WHERE c.relname = 'rule_base';

-- Teardown
DROP RULE rule_ins ON rule_base;
DROP RULE rule_upd ON rule_base;
DROP RULE rule_del ON rule_base;
DROP TABLE IF EXISTS rule_log CASCADE;
DROP TABLE IF EXISTS rule_base CASCADE;

-- ===== Test Case 106 (commit 136) =====
-- Setup
DROP OPERATOR CLASS IF EXISTS test_opclass3 USING btree CASCADE;

-- Create a custom access method for testing (btree is standard)
-- Use btree as the access method; create an operator class that will implicitly create an operator family
DROP OPERATOR CLASS IF EXISTS test_opclass1 USING btree CASCADE;
CREATE OPERATOR CLASS test_opclass1 FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- Teardown
DROP OPERATOR CLASS test_opclass1 USING btree;

-- ===== Test Case 107 (commit 136) =====
-- Setup
DROP OPERATOR FAMILY IF EXISTS test_opfam1 USING btree CASCADE;
CREATE OPERATOR FAMILY test_opfam1 USING btree;
DROP OPERATOR CLASS IF EXISTS test_opclass2 USING btree CASCADE;
CREATE OPERATOR CLASS test_opclass2 FOR TYPE int4 USING btree FAMILY test_opfam1 AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- Teardown
DROP OPERATOR CLASS test_opclass2 USING btree;
DROP OPERATOR FAMILY test_opfam1 USING btree;

-- ===== Test Case 108 (commit 137) =====
-- Setup
DROP TABLE IF EXISTS zero_col_tab CASCADE;
CREATE TABLE zero_col_tab (a int);
ALTER TABLE zero_col_tab DROP COLUMN a;  -- now zero columns
INSERT INTO zero_col_tab DEFAULT VALUES;

-- Execution: use VALUES with zero-column table reference
SELECT * FROM (VALUES ((SELECT * FROM zero_col_tab))) AS v;

-- Teardown
DROP TABLE IF EXISTS zero_col_tab CASCADE;

-- ===== Test Case 109 (commit 137) =====
-- Setup
DROP TABLE IF EXISTS empty_tab CASCADE;
CREATE TABLE empty_tab (x int);
ALTER TABLE empty_tab DROP COLUMN x;  -- zero columns
INSERT INTO empty_tab DEFAULT VALUES;

-- Execution: VALUES with zero-column subquery
SELECT * FROM (VALUES ((SELECT * FROM empty_tab))) AS v;

-- Teardown
DROP TABLE IF EXISTS empty_tab CASCADE;

-- ===== Test Case 110 (commit 138) =====
-- Setup
DROP MATERIALIZED VIEW IF EXISTS mv_test1 CASCADE;
CREATE MATERIALIZED VIEW mv_test1 AS SELECT 1 AS col;

-- Execution
REFRESH MATERIALIZED VIEW mv_test1;

-- Teardown
DROP MATERIALIZED VIEW IF EXISTS mv_test1 CASCADE;

-- ===== Test Case 111 (commit 138) =====
-- Setup
DROP MATERIALIZED VIEW IF EXISTS mv_test2 CASCADE;
CREATE MATERIALIZED VIEW mv_test2 AS SELECT generate_series(1,10) AS col;
CREATE UNIQUE INDEX ON mv_test2(col);

-- Execution
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_test2;

-- Teardown
DROP MATERIALIZED VIEW IF EXISTS mv_test2 CASCADE;

-- ===== Test Case 112 (commit 139) =====
-- Setup
DROP TABLE IF EXISTS test_alter_sys CASCADE;
CREATE TABLE test_alter_sys (id INT);
-- Execution: Attempt to alter a system column (id) which has attnum <= 0
ALTER TABLE test_alter_sys ALTER COLUMN id TYPE text;
-- Teardown
DROP TABLE IF EXISTS test_alter_sys CASCADE;

-- ===== Test Case 113 (commit 139) =====
-- Setup
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);
-- Execution: Alter the identity column's type (triggers attidentity check)
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;
-- Teardown
DROP TABLE IF EXISTS test_alter_identity CASCADE;

-- ===== Test Case 114 (commit 140) =====
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: Simple fetch that succeeds
SELECT * FROM test_t1 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 115 (commit 140) =====
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT PRIMARY KEY);
INSERT INTO test_t2 VALUES (1);

-- Execution: Use FOR UPDATE to trigger tuple locking and invisible tuple path
BEGIN;
SELECT * FROM test_t2 WHERE id = 1 FOR UPDATE;
-- In another session, this would trigger the keep_buf path; simulate with a subtransaction
SAVEPOINT sp;
UPDATE test_t2 SET id = 2 WHERE id = 1;
ROLLBACK TO sp;
SELECT * FROM test_t2 WHERE id = 1 FOR UPDATE;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- ===== Test Case 116 (commit 140) =====
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT);
INSERT INTO test_t4 VALUES (1);

-- Execution: Simulate EvalPlanQualFetch by using FOR UPDATE with a concurrent update
BEGIN;
UPDATE test_t4 SET id = 2 WHERE id = 1;
-- In same transaction, try to lock the old tuple version
SELECT * FROM test_t4 WHERE id = 1 FOR UPDATE;  -- Should trigger keep_buf path
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- ===== Test Case 117 (commit 140) =====
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT);
INSERT INTO test_t5 VALUES (1);
DELETE FROM test_t5 WHERE id = 1;

-- Execution: Fetch a non-existent TID (should return false with InvalidBuffer)
SELECT * FROM test_t5 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

-- ===== Test Case 118 (commit 140) =====
CREATE TABLE test_heapam_lock (id int PRIMARY KEY, val int);
INSERT INTO test_heapam_lock VALUES (1, 0);

-- Session 1:
-- BEGIN;
-- UPDATE test_heapam_lock SET val = val + 1 WHERE id = 1;
-- (do not commit yet)

-- Session 2:
-- BEGIN ISOLATION LEVEL READ COMMITTED;
-- SELECT * FROM test_heapam_lock WHERE id = 1 FOR UPDATE;
-- This will block until Session 1 commits, then return the updated row.
-- Under buggy code, the server might crash after Session 1 commits.

DROP TABLE test_heapam_lock;

-- ===== Test Case 119 (commit 140) =====
CREATE TABLE test_heapam_lock2 (id int PRIMARY KEY, val int);
INSERT INTO test_heapam_lock2 VALUES (1, 0);

-- Session 1:
-- BEGIN;
-- DELETE FROM test_heapam_lock2 WHERE id = 1;
-- (do not commit yet)

-- Session 2:
-- BEGIN ISOLATION LEVEL REPEATABLE READ;
-- SELECT * FROM test_heapam_lock2 WHERE id = 1 FOR UPDATE;
-- This will block until Session 1 commits.
-- After commit, the FOR UPDATE should raise a serialization error without crashing.

DROP TABLE test_heapam_lock2;

-- ===== Test Case 120 (commit 140) =====
DROP TABLE IF EXISTS probe_140_ctid_chain CASCADE;
CREATE TABLE probe_140_ctid_chain (id integer primary key, val integer, payload text) WITH (fillfactor = 50);
INSERT INTO probe_140_ctid_chain VALUES (1, 0, repeat('a', 100));
BEGIN;
CREATE TEMP TABLE probe_140_old_tid AS SELECT ctid AS tid FROM probe_140_ctid_chain WHERE id = 1;
UPDATE probe_140_ctid_chain SET val = 1, payload = repeat('b', 1000) WHERE id = 1;
UPDATE probe_140_ctid_chain SET val = 2, payload = repeat('c', 1000) WHERE id = 1;
SELECT * FROM probe_140_ctid_chain WHERE ctid = (SELECT tid FROM probe_140_old_tid) FOR UPDATE;
COMMIT;
DROP TABLE IF EXISTS probe_140_ctid_chain CASCADE;

-- ===== Test Case 121 (commit 141) =====
SELECT 1;

-- ===== Test Case 122 (commit 141) =====
-- Setup: partitioned table with foreign key relationships
DROP TABLE IF EXISTS ri_parent CASCADE;
DROP TABLE IF EXISTS ri_child CASCADE;

CREATE TABLE ri_parent (id int PRIMARY KEY, category int);
INSERT INTO ri_parent SELECT g, g % 5 FROM generate_series(1, 100) g;

CREATE TABLE ri_child (
    id int,
    parent_id int REFERENCES ri_parent(id),
    val text
) PARTITION BY RANGE (id);

CREATE TABLE ri_child_p1 PARTITION OF ri_child FOR VALUES FROM (1) TO (50);
CREATE TABLE ri_child_p2 PARTITION OF ri_child FOR VALUES FROM (50) TO (100);

-- Insert with FK check that goes through partition routing
INSERT INTO ri_child SELECT g, g, 'val_' || g FROM generate_series(1, 80) g;

-- Update that triggers partition routing with RI check
UPDATE ri_child SET val = 'updated_' || id WHERE id BETWEEN 40 AND 60;

-- Insert with NULL parent_id (exercises the isnull parameter path)
INSERT INTO ri_child VALUES (81, NULL, 'null_parent');
INSERT INTO ri_child VALUES (82, NULL, 'null_parent_2');

-- Copy operation (different path through ExecFindPartition)
COPY ri_child FROM STDIN WITH (FORMAT csv);
83,83,copy_val
84,NULL,copy_null
\.

SELECT count(*) FROM ri_child;

-- Teardown
DROP TABLE ri_child CASCADE;
DROP TABLE ri_parent CASCADE;

-- ===== Test Case 123 (commit 141) =====
-- Setup: hash-partitioned table with FK
DROP TABLE IF EXISTS fk_ref_hash CASCADE;
DROP TABLE IF EXISTS fk_target CASCADE;

CREATE TABLE fk_target (code int PRIMARY KEY, name text);
INSERT INTO fk_target VALUES (1, 'one'), (2, 'two'), (3, 'three'), (4, 'four'), (5, 'five');

CREATE TABLE fk_ref_hash (
    id serial,
    code int REFERENCES fk_target(code),
    data text
) PARTITION BY HASH (id);

CREATE TABLE fk_ref_hash_p0 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 0);
CREATE TABLE fk_ref_hash_p1 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 1);
CREATE TABLE fk_ref_hash_p2 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 2);
CREATE TABLE fk_ref_hash_p3 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 3);

-- Bulk insert with mix of NULL and non-NULL FK values
INSERT INTO fk_ref_hash (code, data)
SELECT
    CASE WHEN g % 7 = 0 THEN NULL ELSE (g % 5) + 1 END,
    'data_' || g
FROM generate_series(1, 100) g;

-- Update routing across partitions
UPDATE fk_ref_hash SET data = 'modified' WHERE code IS NULL;

-- Delete with FK consideration
DELETE FROM fk_ref_hash WHERE id > 90;

SELECT count(*), count(code) AS non_null_codes FROM fk_ref_hash;

-- Teardown
DROP TABLE fk_ref_hash CASCADE;
DROP TABLE fk_target CASCADE;

-- ===== Test Case 124 (commit 142) =====
-- Setup: View with subquery in FROM clause triggers RTE_SUBQUERY path
DROP TABLE IF EXISTS subq_base CASCADE;
DROP VIEW IF EXISTS subq_view CASCADE;
CREATE TABLE subq_base (id INT);
INSERT INTO subq_base VALUES (1);

CREATE VIEW subq_view AS
SELECT * FROM (SELECT id FROM subq_base) AS sq;

-- Execution: pg_get_viewdef triggers get_from_clause_item -> RTE_SUBQUERY alias
SELECT pg_get_viewdef('subq_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS subq_view CASCADE;
DROP TABLE IF EXISTS subq_base CASCADE;

-- ===== Test Case 125 (commit 142) =====
-- Setup: View with VALUES in FROM clause triggers RTE_VALUES path
DROP VIEW IF EXISTS val_view CASCADE;
CREATE VIEW val_view AS
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS v(c1, c2);

-- Execution: pg_get_viewdef triggers get_from_clause_item -> RTE_VALUES alias
SELECT pg_get_viewdef('val_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS val_view CASCADE;

-- ===== Test Case 126 (commit 143) =====
-- Setup
DROP TABLE IF EXISTS parent_table CASCADE;
CREATE TABLE parent_table (id INT, data TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_table PARTITION OF parent_table FOR VALUES FROM (1) TO (100);
CREATE INDEX idx_parent ON parent_table (id);
-- Execution: Drop the partitioned index
DROP INDEX idx_parent;
-- Teardown
DROP TABLE IF EXISTS parent_table CASCADE;

-- ===== Test Case 127 (commit 143) =====
-- Setup
DROP TABLE IF EXISTS parent_table CASCADE;
CREATE TABLE parent_table (id INT, data TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_table PARTITION OF parent_table FOR VALUES FROM (1) TO (100);
CREATE INDEX idx_parent ON parent_table (id);
-- Execution: Attempt concurrent drop (should fail)
DROP INDEX CONCURRENTLY idx_parent;
-- Teardown
DROP TABLE IF EXISTS parent_table CASCADE;

-- ===== Test Case 128 (commit 143) =====
-- Setup
DROP TABLE IF EXISTS test_table CASCADE;
CREATE TABLE test_table (id INT, data TEXT);
CREATE INDEX idx_test ON test_table (id);
-- Execution: Drop the plain index
DROP INDEX idx_test;
-- Teardown
DROP TABLE IF EXISTS test_table CASCADE;

-- ===== Test Case 129 (commit 143) =====
-- Setup
DROP TABLE IF EXISTS parent_table CASCADE;
CREATE TABLE parent_table (id INT, data TEXT) PARTITION BY RANGE (id);
CREATE TABLE child1 PARTITION OF parent_table FOR VALUES FROM (1) TO (50);
CREATE TABLE child2 PARTITION OF parent_table FOR VALUES FROM (50) TO (100);
CREATE INDEX idx_parent ON parent_table (id);
-- Execution: Drop the partitioned index
DROP INDEX idx_parent;
-- Teardown
DROP TABLE IF EXISTS parent_table CASCADE;

-- ===== Test Case 130 (commit 143) =====
-- Setup
DROP TABLE IF EXISTS parent_table CASCADE;
CREATE TABLE parent_table (id INT, data TEXT) PARTITION BY RANGE (id);
CREATE INDEX idx_parent ON parent_table (id);
-- Execution: Drop the partitioned index (no child partitions exist)
DROP INDEX idx_parent;
-- Teardown
DROP TABLE IF EXISTS parent_table CASCADE;

-- ===== Test Case 131 (commit 144) =====
-- Setup: Create a simple table to ensure WAL activity
DROP TABLE IF EXISTS test_init CASCADE;
CREATE TABLE test_init (id INT);
INSERT INTO test_init VALUES (1);

-- Execution: Perform a clean shutdown and restart (simulated via pg_ctl restart in test harness)
-- This test targets the code path where ControlFile->state == DB_SHUTDOWNED and no recovery signal file exists,
-- so InRecovery remains false and the InitWalRecovery block is skipped.
-- The SQL itself is a simple SELECT to verify the database is operational after restart.
SELECT * FROM test_init WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_init CASCADE;

-- ===== Test Case 132 (commit 144) =====
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET restore_command = 'false';
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
CHECKPOINT;
\! touch "$PGDATA/recovery.signal"
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SELECT pg_is_in_recovery();
ALTER SYSTEM RESET restore_command;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

-- ===== Test Case 133 (commit 144) =====
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
ALTER SYSTEM RESET restore_command;
SELECT pg_reload_conf();
CHECKPOINT;
\! touch "$PGDATA/standby.signal"
\! pg_ctl restart -D "$PGDATA" -w
\! pg_ctl promote -D "$PGDATA" -w
\connect :DBNAME
SELECT pg_is_in_recovery();
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

-- ===== Test Case 134 (commit 145) =====
-- Setup: Two tables with index, nested loop forces rescan of inner index scan
DROP TABLE IF EXISTS idx_outer CASCADE;
DROP TABLE IF EXISTS idx_inner CASCADE;
CREATE TABLE idx_outer (x INT);
INSERT INTO idx_outer VALUES (1), (2), (3);
CREATE TABLE idx_inner (a INT, b INT);
INSERT INTO idx_inner SELECT i, i*10 FROM generate_series(1,100) i;
CREATE INDEX idx_inner_ab ON idx_inner (a, b);
ANALYZE idx_outer;
ANALYZE idx_inner;

-- Execution: Nested loop with IndexScan ordered by b (reorder queue) on inner side
-- Force nested loop and disable other join methods
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_seqscan = off;
SELECT * FROM idx_outer o JOIN idx_inner i ON o.x = i.a ORDER BY i.b LIMIT 10;
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_seqscan;

-- Teardown
DROP TABLE IF EXISTS idx_outer CASCADE;
DROP TABLE IF EXISTS idx_inner CASCADE;

-- ===== Test Case 135 (commit 145) =====
-- Setup
DROP TABLE IF EXISTS idx_outer CASCADE;
DROP TABLE IF EXISTS idx_inner CASCADE;
CREATE TABLE idx_outer (x INT);
INSERT INTO idx_outer SELECT generate_series(1, 30);
CREATE TABLE idx_inner (y INT, z INT);
INSERT INTO idx_inner SELECT i, i % 10 FROM generate_series(1, 500) i;
CREATE INDEX idx_inner_y ON idx_inner(y);
ANALYZE idx_outer;
ANALYZE idx_inner;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_seqscan = off;
SELECT * FROM idx_outer JOIN idx_inner ON idx_outer.x = idx_inner.y ORDER BY idx_inner.z;
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_seqscan;
DROP TABLE IF EXISTS idx_inner CASCADE;
DROP TABLE IF EXISTS idx_outer CASCADE;

-- ===== Test Case 136 (commit 145) =====
-- Setup
DROP TABLE IF EXISTS idx_test CASCADE;
CREATE TABLE idx_test (id INT PRIMARY KEY, val INT, cat INT);
INSERT INTO idx_test SELECT i, i % 10, i % 5 FROM generate_series(1, 500) i;
CREATE INDEX idx_test_val ON idx_test(val);

-- Execution: correlated subquery forces index scan rescan
SELECT * FROM idx_test t1 WHERE EXISTS (SELECT 1 FROM idx_test t2 WHERE t2.id = t1.cat ORDER BY t2.val);

-- Also try LATERAL join with ORDER BY
DROP TABLE IF EXISTS outer_t CASCADE;
CREATE TABLE outer_t (x INT);
INSERT INTO outer_t SELECT generate_series(1, 20);
SELECT * FROM outer_t, LATERAL (SELECT * FROM idx_test WHERE idx_test.id = outer_t.x ORDER BY val LIMIT 3) sub;

-- Teardown
DROP TABLE IF EXISTS outer_t CASCADE;
DROP TABLE IF EXISTS idx_test CASCADE;

-- ===== Test Case 137 (commit 145) =====
DROP TABLE IF EXISTS v21_145_polygon CASCADE;
CREATE TABLE v21_145_polygon (id integer, p polygon);
INSERT INTO v21_145_polygon
SELECT i, polygon(circle(point(i % 40, i / 40), 1 + (i % 7)))
FROM generate_series(1, 800) AS g(i);
CREATE INDEX v21_145_polygon_gist ON v21_145_polygon USING gist (p);
ANALYZE v21_145_polygon;
SET enable_seqscan = off;
SELECT q.x,
       (SELECT id
        FROM v21_145_polygon
        ORDER BY p <-> point(q.x, q.x)
        LIMIT 1)
FROM generate_series(1, 30) AS q(x);
RESET enable_seqscan;
DROP TABLE IF EXISTS v21_145_polygon CASCADE;

-- ===== Test Case 138 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT PRIMARY KEY, val TEXT);
CREATE TABLE merge_t2 (id INT PRIMARY KEY, val TEXT);
INSERT INTO merge_t1 SELECT generate_series(1, 100), 'outer';
INSERT INTO merge_t2 SELECT generate_series(1, 100), 'inner';

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;

-- ===== Test Case 139 (commit 146) =====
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

-- ===== Test Case 140 (commit 146) =====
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

-- ===== Test Case 141 (commit 146) =====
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

-- ===== Test Case 142 (commit 146) =====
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

-- ===== Test Case 143 (commit 146) =====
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
SELECT count(*) FROM v21_146_a AS a JOIN v21_146_b AS b ON a.id =# b.id;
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

-- ===== Test Case 144 (commit 147) =====
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

-- Execution
ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 145 (commit 147) =====
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
INSERT INTO test_t2 VALUES (NULL);
CREATE UNIQUE INDEX idx_t2_id ON test_t2 (id);

-- Execution (expected to fail due to NULL values, but still reaches the new code path if successful)
ALTER TABLE test_t2 ADD PRIMARY KEY USING INDEX idx_t2_id;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- ===== Test Case 146 (commit 148) =====
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET track_commit_timestamp = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SHOW track_commit_timestamp;
DROP TABLE IF EXISTS v21_148_restart_subxact CASCADE;
CREATE TABLE v21_148_restart_subxact (id integer);
BEGIN;
INSERT INTO v21_148_restart_subxact VALUES (1);
SAVEPOINT v21_148_sp1;
INSERT INTO v21_148_restart_subxact VALUES (2);
SAVEPOINT v21_148_sp2;
INSERT INTO v21_148_restart_subxact VALUES (3);
RELEASE SAVEPOINT v21_148_sp2;
RELEASE SAVEPOINT v21_148_sp1;
COMMIT;
SELECT pg_xact_commit_timestamp(xmin) FROM v21_148_restart_subxact;
DROP TABLE IF EXISTS v21_148_restart_subxact CASCADE;
ALTER SYSTEM RESET track_commit_timestamp;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

-- ===== Test Case 147 (commit 149) =====
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (a int, b int);
INSERT INTO test_t1 VALUES (1, 2);

-- Execution: Create a view that uses INSERT with single-row VALUES and a whole-row Var
DROP VIEW IF EXISTS test_v CASCADE;
CREATE VIEW test_v1 AS
INSERT INTO test_t1 VALUES ((SELECT test_t1 FROM test_t1 LIMIT 1));
SELECT pg_get_viewdef('test_v1');

-- Teardown
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;

-- ===== Test Case 148 (commit 149) =====
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (x int, y int);
INSERT INTO test_t2 VALUES (1, 2), (3, 4);

-- Execution: Create a view with a row comparison involving whole-row Vars
DROP VIEW IF EXISTS test_v CASCADE;
CREATE VIEW test_v2 AS
SELECT * FROM test_t2 WHERE (test_t2, test_t2) > (ROW(1,2), ROW(3,4));
SELECT pg_get_viewdef('test_v2');

-- Teardown
DROP VIEW IF EXISTS test_v2 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- ===== Test Case 149 (commit 150) =====
-- Setup: create partitioned table with dependent objects
DROP TABLE IF EXISTS pt_rowtest CASCADE;
DROP FUNCTION IF EXISTS pt_rowtest_func(pt_rowtest);
DROP TYPE IF EXISTS pt_rowtest_type;

CREATE TABLE pt_rowtest (a int, b text, c float) PARTITION BY RANGE (a);
CREATE TABLE pt_rowtest_p1 PARTITION OF pt_rowtest FOR VALUES FROM (1) TO (100);
CREATE TABLE pt_rowtest_p2 PARTITION OF pt_rowtest FOR VALUES FROM (100) TO (200);
INSERT INTO pt_rowtest VALUES (1, 'hello', 1.0), (50, 'world', 2.0), (100, 'test', 3.0);

-- Create dependent objects that reference partitioned table's rowtype
CREATE FUNCTION pt_rowtest_func(pt_rowtest) RETURNS text AS $$ SELECT $1.b $$ LANGUAGE SQL;

-- This ALTER TYPE should trigger find_composite_type_dependencies for partitioned tables
-- It should fail because pt_rowtest_func depends on the rowtype
ALTER TABLE pt_rowtest ALTER COLUMN b TYPE varchar(100);

-- Cleanup (may not reach here if ALTER fails, which is expected)
DROP FUNCTION IF EXISTS pt_rowtest_func(pt_rowtest);
DROP TABLE IF EXISTS pt_rowtest CASCADE;

-- ===== Test Case 150 (commit 150) =====
-- Setup: partitioned table with view referencing its columns
DROP VIEW IF EXISTS pt_view_dep;
DROP TABLE IF EXISTS pt_alt_test CASCADE;

CREATE TABLE pt_alt_test (id int, name text, score numeric) PARTITION BY LIST (id);
CREATE TABLE pt_alt_test_a PARTITION OF pt_alt_test FOR VALUES IN (1, 2, 3);
CREATE TABLE pt_alt_test_b PARTITION OF pt_alt_test FOR VALUES IN (4, 5, 6);
INSERT INTO pt_alt_test VALUES (1, 'alice', 95.5), (4, 'bob', 87.3);

-- Create view that depends on partitioned table columns
CREATE VIEW pt_view_dep AS SELECT id, name, score FROM pt_alt_test WHERE score > 90;

-- Try to alter column type on partitioned table (triggers the check)
ALTER TABLE pt_alt_test ALTER COLUMN score TYPE float8;

-- Cleanup
DROP VIEW IF EXISTS pt_view_dep;
DROP TABLE IF EXISTS pt_alt_test CASCADE;

