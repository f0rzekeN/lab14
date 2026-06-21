\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
DROP VIEW IF EXISTS v_func_t CASCADE;
DROP VIEW IF EXISTS v_func_alias CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
DROP VIEW IF EXISTS v_nested_cte CASCADE;
DROP VIEW IF EXISTS v_cte_expr CASCADE;
DROP TABLE IF EXISTS dml_base CASCADE;
DROP TABLE IF EXISTS dml_target CASCADE;
DROP TABLE IF EXISTS self_disamb CASCADE;
DROP TABLE IF EXISTS mycte CASCADE;
DROP TABLE IF EXISTS lat_t CASCADE;
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
DROP FUNCTION IF EXISTS custom_gen CASCADE;

CREATE SCHEMA sch1;
CREATE SCHEMA sch2;
CREATE TABLE sch1.conflict_t (id INT);
CREATE TABLE sch2.conflict_t (id INT);
CREATE TABLE self_disamb (id INT);
CREATE TABLE mycte (id INT, val INT);
CREATE TABLE lat_t (x INT);
CREATE TABLE dml_base (id INT);
CREATE TABLE dml_target (id INT);

CREATE FUNCTION custom_gen() RETURNS SETOF int AS $$ SELECT g FROM generate_series(1,5) g $$ LANGUAGE SQL;

-- Views that trigger different RTE kinds in get_rte_alias
CREATE VIEW v_func_t AS SELECT * FROM generate_series(1, 3);
CREATE VIEW v_func_alias AS SELECT * FROM custom_gen() AS cg;
CREATE VIEW v_subq AS SELECT * FROM (SELECT 1 AS a) AS sub;
CREATE VIEW v_vals AS SELECT * FROM (VALUES (1,2), (3,4)) AS v(a, b);
CREATE VIEW v_noalias AS SELECT sch1.conflict_t.id, sch2.conflict_t.id AS id2 FROM sch1.conflict_t, sch2.conflict_t;
CREATE VIEW v_cte_noalias AS WITH mycte AS (SELECT 2 AS id, 20 AS val) SELECT mycte.id, mycte_1.id AS tbl_id FROM mycte, mycte AS mycte_1 WHERE mycte.id = mycte_1.val;
CREATE VIEW v_self_disamb AS SELECT self_disamb.id, self_disamb_1.id AS id2 FROM self_disamb, self_disamb self_disamb_1;
CREATE VIEW v_lat AS SELECT * FROM lat_t, LATERAL (SELECT generate_series(1, lat_t.x)) AS lat(val);
CREATE VIEW v_nested_cte AS SELECT * FROM (WITH nested_cte AS (SELECT 1 AS id) SELECT * FROM nested_cte) AS nested_cte;
CREATE VIEW v_cte_expr AS WITH cte AS (SELECT 1+1 AS expr) SELECT cte.expr FROM cte;

-- Rules with different DML targets and alias scenarios
CREATE RULE rule_ins AS ON INSERT TO dml_base DO INSTEAD INSERT INTO dml_target AS custom_alias VALUES (NEW.id);
CREATE RULE rule_upd_alias AS ON INSERT TO dml_base DO INSTEAD UPDATE dml_target AS upd_alias SET id = 2;
CREATE RULE rule_del_alias AS ON INSERT TO dml_base DO INSTEAD DELETE FROM dml_target AS del_alias;
CREATE RULE rule_sel_func AS ON INSERT TO dml_base DO INSTEAD SELECT * FROM generate_series(1, 3);
CREATE RULE rule_sel_cte AS ON INSERT TO dml_base DO INSTEAD WITH mycte AS (SELECT 1 AS id) SELECT * FROM mycte;
CREATE RULE rule_sel_vals AS ON INSERT TO dml_base DO INSTEAD SELECT * FROM (VALUES (1,2)) AS v(x,y);

CREATE RULE rule_ins_no_as AS ON INSERT TO dml_base DO INSTEAD INSERT INTO dml_target VALUES (NEW.id);
CREATE RULE rule_upd_no_as AS ON UPDATE TO dml_base DO INSTEAD UPDATE dml_target SET id = NEW.id;
CREATE RULE rule_del_no_as AS ON DELETE TO dml_base DO INSTEAD DELETE FROM dml_target;

CREATE RULE rule_ins_cte AS ON INSERT TO dml_base DO INSTEAD INSERT INTO dml_target SELECT * FROM (WITH cte AS (SELECT 1 AS id) SELECT * FROM cte) AS sub;

-- Deparse all views and rules
SELECT pg_get_viewdef('v_func_t'::regclass);
SELECT pg_get_viewdef('v_func_alias'::regclass);
SELECT pg_get_viewdef('v_subq'::regclass);
SELECT pg_get_viewdef('v_vals'::regclass);
SELECT pg_get_viewdef('v_noalias'::regclass);
SELECT pg_get_viewdef('v_cte_noalias'::regclass);
SELECT pg_get_viewdef('v_self_disamb'::regclass);
SELECT pg_get_viewdef('v_lat'::regclass);
SELECT pg_get_viewdef('v_nested_cte'::regclass);
SELECT pg_get_viewdef('v_cte_expr'::regclass);

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename IN (
    'rule_ins', 'rule_upd_alias', 'rule_del_alias', 'rule_sel_func', 'rule_sel_cte',
    'rule_ins_no_as', 'rule_upd_no_as', 'rule_del_no_as', 'rule_ins_cte', 'rule_sel_vals'
);

DROP VIEW IF EXISTS v_func_t CASCADE;
DROP VIEW IF EXISTS v_func_alias CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
DROP VIEW IF EXISTS v_nested_cte CASCADE;
DROP VIEW IF EXISTS v_cte_expr CASCADE;

DROP TABLE IF EXISTS dml_base CASCADE;
DROP TABLE IF EXISTS dml_target CASCADE;
DROP TABLE IF EXISTS self_disamb CASCADE;
DROP TABLE IF EXISTS mycte CASCADE;
DROP TABLE IF EXISTS lat_t CASCADE;
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
DROP FUNCTION IF EXISTS custom_gen CASCADE;

-- ===== Test Case 2 (commit 102) =====
SELECT 1;

-- ===== Test Case 3 (commit 103) =====
SELECT 1;

-- ===== Test Case 4 (commit 104) =====
SELECT 1;

-- ===== Test Case 5 (commit 105) =====
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT PRIMARY KEY, val INT, gen INT GENERATED ALWAYS AS (val * 2) STORED);
CREATE OR REPLACE FUNCTION test_trigger_func() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;

CREATE TRIGGER test_trigger_1 BEFORE UPDATE OF val ON test_t1 FOR EACH ROW EXECUTE FUNCTION test_trigger_func();
ALTER TABLE test_t1 ENABLE REPLICA TRIGGER test_trigger_1;

INSERT INTO test_t1 (id, val) VALUES (1, 10);
UPDATE test_t1 SET val = 20 WHERE id = 1;
INSERT INTO test_t1 (id, val) VALUES (1, 30) ON CONFLICT (id) DO UPDATE SET val = EXCLUDED.val;

BEGIN;
DECLARE c CURSOR FOR SELECT * FROM test_t1 WHERE id = 1 FOR UPDATE;
FETCH c;
UPDATE test_t1 SET val = 40 WHERE CURRENT OF c;
COMMIT;

DROP TABLE IF EXISTS test_part CASCADE;
CREATE TABLE test_part (id INT, val INT, gen INT GENERATED ALWAYS AS (val * 2) STORED) PARTITION BY LIST (id);
CREATE TABLE test_part_1 PARTITION OF test_part FOR VALUES IN (1);
CREATE TABLE test_part_2 PARTITION OF test_part FOR VALUES IN (2);
CREATE TRIGGER part_trig BEFORE UPDATE OF val ON test_part FOR EACH ROW EXECUTE FUNCTION test_trigger_func();

INSERT INTO test_part (id, val) VALUES (1, 10);
UPDATE test_part SET id = 2, val = 20 WHERE id = 1;

DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_part CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func CASCADE;

-- ===== Test Case 6 (commit 106) =====
SET enable_hashagg = off;
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());
RESET enable_hashagg;

-- ===== Test Case 7 (commit 107) =====
DROP TABLE IF EXISTS test_opt CASCADE;
CREATE TABLE test_opt (id INT, val INT);
INSERT INTO test_opt VALUES (1, 10), (2, 20);

SELECT * FROM (SELECT * FROM test_opt) sub WHERE id = 1;
SELECT * FROM test_opt t1 WHERE EXISTS (SELECT 1 FROM test_opt t2 WHERE t1.id = t2.id);
SELECT * FROM (SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt) sub_union;
SELECT * FROM (SELECT * FROM (SELECT * FROM (SELECT * FROM test_opt) s1) s2) s3;

DROP TABLE IF EXISTS test_opt CASCADE;

-- ===== Test Case 8 (commit 108) =====
DROP TABLE IF EXISTS t1, t2, t3 CASCADE;
CREATE TABLE t1 (a int, val int);
CREATE TABLE t2 (a int, val int);
CREATE TABLE t3 (a int, val int);
INSERT INTO t1 VALUES (1, 10), (2, 20);
INSERT INTO t2 VALUES (1, 100);
INSERT INTO t3 VALUES (2, 200);

SELECT * FROM (SELECT a, val FROM t2 UNION ALL SELECT a, val FROM t3) u;

SELECT t1.a, u.expr
FROM t1
LEFT JOIN (
    SELECT a, val + 1 AS expr FROM t2
    UNION ALL
    SELECT a, val + 2 AS expr FROM t3
) u ON t1.a = u.a;

SELECT *
FROM t1
LEFT JOIN LATERAL (
    SELECT val FROM t2 WHERE t2.a = t1.a
    UNION ALL
    SELECT val FROM t3 WHERE t3.a = t1.a
) u ON true;

DROP TABLE IF EXISTS t1, t2, t3 CASCADE;

-- ===== Test Case 9 (commit 109) =====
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

INSERT INTO t_idx SELECT i%100, i%100 FROM generate_series(1, 10000) i;
INSERT INTO t_dummy SELECT i%100 FROM generate_series(1, 100) i;
INSERT INTO t_part_1_1 SELECT i%100, i%100 FROM generate_series(1, 100) i;
INSERT INTO t_part_2 SELECT i%100+100, i%100+100 FROM generate_series(1, 100) i;
ANALYZE t_idx, t_dummy, t_part;

SET enable_hashjoin = off;
SET enable_mergejoin = off;

EXPLAIN (COSTS OFF)
SELECT * FROM t_dummy JOIN
  (SELECT * FROM t_idx UNION ALL SELECT * FROM t_part) t
ON t_dummy.a = t.a;

SELECT count(*) FROM t_dummy JOIN
  (SELECT * FROM t_idx UNION ALL SELECT * FROM t_part) t
ON t_dummy.a = t.a;

RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS t_idx CASCADE;
DROP TABLE IF EXISTS t_dummy CASCADE;
DROP TABLE IF EXISTS t_part CASCADE;

-- ===== Test Case 10 (commit 110) =====
SELECT 1;

-- ===== Test Case 11 (commit 111) =====
SELECT 1;

-- ===== Test Case 12 (commit 112) =====
DROP TABLE IF EXISTS test_vac_perm CASCADE;
CREATE TABLE test_vac_perm (id INT);

DROP ROLE IF EXISTS vac_test_user;
CREATE ROLE vac_test_user LOGIN;

SELECT set_config('role', 'vac_test_user', false);

VACUUM pg_database;
VACUUM pg_class;
VACUUM test_vac_perm;

ANALYZE pg_database;
ANALYZE pg_class;
ANALYZE test_vac_perm;

SELECT set_config('role', 'none', false);
DROP TABLE test_vac_perm CASCADE;
DROP ROLE vac_test_user;

-- ===== Test Case 13 (commit 113) =====
DROP TABLE IF EXISTS test_endpoint_limit CASCADE;
CREATE TABLE test_endpoint_limit (
  id integer PRIMARY KEY,
  filler text
) WITH (fillfactor = 10);

INSERT INTO test_endpoint_limit SELECT i, 'survivor' FROM generate_series(1, 10) AS g(i);
ANALYZE test_endpoint_limit;

BEGIN;
INSERT INTO test_endpoint_limit
SELECT 100000 + i, repeat('a', 100) FROM generate_series(1, 5000) AS g(i);
ROLLBACK;

EXPLAIN SELECT * FROM test_endpoint_limit WHERE id > 100000;

DROP TABLE IF EXISTS test_endpoint_limit CASCADE;

-- ===== Test Case 14 (commit 114) =====
DROP TABLE IF EXISTS hash_split_test CASCADE;
CREATE TABLE hash_split_test (id INT);
CREATE INDEX hash_split_idx ON hash_split_test USING hash (id);

INSERT INTO hash_split_test SELECT generate_series(1, 50000);

DROP TABLE IF EXISTS hash_split_test CASCADE;

-- ===== Test Case 15 (commit 115) =====
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 20) AS g;

CHECKPOINT;
VACUUM (FREEZE) probe_115_visible;

UPDATE probe_115_visible SET payload = repeat('u', 100) WHERE id <= 5;
VACUUM probe_115_visible;

SELECT count(*) FROM probe_115_visible;

DROP TABLE IF EXISTS probe_115_visible CASCADE;

-- ===== Test Case 16 (commit 116) =====
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

CREATE OR REPLACE FUNCTION test_runner_116_1() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'CREATE OR REPLACE FUNCTION test_bad_func_normal() RETURNS INT AS $func$
        BEGIN
            RETURN 1
        END;
        $func$ LANGUAGE plpgsql;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected syntax error caught: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

SELECT test_runner_116_1();

DROP FUNCTION test_runner_116_1();
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

-- ===== Test Case 17 (commit 117) =====
DROP TABLE IF EXISTS pk_tbl CASCADE;
DROP TABLE IF EXISTS fk_parted CASCADE;
CREATE TABLE pk_tbl (id INT PRIMARY KEY);
CREATE TABLE fk_parted (id INT, pk_id INT REFERENCES pk_tbl(id)) PARTITION BY LIST (id);
CREATE TABLE fk_part1 PARTITION OF fk_parted FOR VALUES IN (1);
CREATE TABLE fk_part2 (id INT, pk_id INT);
ALTER TABLE fk_parted ATTACH PARTITION fk_part2 FOR VALUES IN (2);

DROP TABLE IF EXISTS pk_parted CASCADE;
DROP TABLE IF EXISTS fk_tbl CASCADE;
CREATE TABLE pk_parted (id INT PRIMARY KEY) PARTITION BY LIST (id);
CREATE TABLE pk_part1 PARTITION OF pk_parted FOR VALUES IN (1);
CREATE TABLE fk_tbl (id INT, pk_id INT REFERENCES pk_parted(id));
CREATE TABLE pk_part2 (id INT NOT NULL);
ALTER TABLE pk_parted ATTACH PARTITION pk_part2 FOR VALUES IN (2);

ALTER TABLE fk_parted DETACH PARTITION fk_part1;
ALTER TABLE pk_parted DETACH PARTITION pk_part1;

DROP TABLE IF EXISTS pk_tbl CASCADE;
DROP TABLE IF EXISTS fk_parted CASCADE;
DROP TABLE IF EXISTS pk_parted CASCADE;
DROP TABLE IF EXISTS fk_tbl CASCADE;

-- ===== Test Case 18 (commit 118) =====
DROP TABLE IF EXISTS test_t1_u118 CASCADE;
CREATE TABLE test_t1_u118 (id INT);

-- Test INSERT rule named _RETURN
BEGIN;
CREATE RULE "_RETURN" AS ON INSERT TO test_t1_u118 DO INSTEAD NOTHING;
ROLLBACK;

-- Test UPDATE rule named _RETURN
BEGIN;
CREATE RULE "_RETURN" AS ON UPDATE TO test_t1_u118 DO INSTEAD NOTHING;
ROLLBACK;

-- Test DELETE rule named _RETURN
BEGIN;
CREATE RULE "_RETURN" AS ON DELETE TO test_t1_u118 DO INSTEAD NOTHING;
ROLLBACK;

DROP TABLE IF EXISTS test_t1_u118 CASCADE;

-- Test on view
DROP VIEW IF EXISTS test_v2_u118 CASCADE;
DROP TABLE IF EXISTS test_t2_u118 CASCADE;
CREATE TABLE test_t2_u118 (id INT);
CREATE VIEW test_v2_u118 AS SELECT * FROM test_t2_u118;

BEGIN;
CREATE OR REPLACE RULE "_RETURN" AS ON INSERT TO test_v2_u118 DO INSTEAD NOTHING;
ROLLBACK;

BEGIN;
CREATE OR REPLACE RULE "_RETURN" AS ON UPDATE TO test_v2_u118 DO INSTEAD NOTHING;
ROLLBACK;

BEGIN;
CREATE OR REPLACE RULE "_RETURN" AS ON DELETE TO test_v2_u118 DO INSTEAD NOTHING;
ROLLBACK;

DROP VIEW IF EXISTS test_v2_u118 CASCADE;
DROP TABLE IF EXISTS test_t2_u118 CASCADE;

-- Test with explicit DO also
DROP TABLE IF EXISTS test_t3_u118 CASCADE;
CREATE TABLE test_t3_u118 (id INT);

BEGIN;
CREATE RULE "_RETURN" AS ON INSERT TO test_t3_u118 DO ALSO SELECT 1;
ROLLBACK;

DROP TABLE IF EXISTS test_t3_u118 CASCADE;

-- ===== Test Case 19 (commit 119) =====
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a');

CREATE VIEW v_row_expr_test AS
SELECT (ROW(id, label)).f1 AS field_val FROM graph_nodes;

SELECT pg_get_viewdef('v_row_expr_test'::regclass);

DROP VIEW v_row_expr_test;
DROP TABLE IF EXISTS graph_nodes CASCADE;

-- ===== Test Case 20 (commit 119) =====
DROP TABLE IF EXISTS hierarchy CASCADE;
CREATE TABLE hierarchy(id int PRIMARY KEY, mgr_id int, name text);
INSERT INTO hierarchy VALUES (1, NULL, 'CEO'), (2, 1, 'VP1');

CREATE VIEW v_hierarchy_row AS
SELECT h1.id, (ROW(h1.name, h2.name)).f2 AS mgr_name
FROM hierarchy h1
LEFT JOIN hierarchy h2 ON h1.mgr_id = h2.id;

SELECT pg_get_viewdef('v_hierarchy_row'::regclass);

DROP VIEW v_hierarchy_row;
DROP TABLE IF EXISTS hierarchy CASCADE;

-- ===== Test Case 21 (commit 120) =====
DROP VIEW IF EXISTS test_view1 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
CREATE TABLE base_t1 (a INT DEFAULT 100, b INT DEFAULT 200, c INT);
CREATE VIEW test_view1 AS SELECT * FROM base_t1;

CREATE RULE test_rule1 AS ON INSERT TO test_view1 DO ALSO INSERT INTO base_t1 VALUES (NEW.a, NEW.b, NEW.c);
INSERT INTO test_view1 VALUES (DEFAULT, DEFAULT, 1), (10, DEFAULT, 2), (DEFAULT, 20, 3), (30, 40, DEFAULT);

DROP TABLE IF EXISTS base_t2 CASCADE;
CREATE TABLE base_t2 (x INT DEFAULT 42, y INT DEFAULT 50, z INT);
CREATE VIEW test_view2 AS SELECT * FROM base_t2;
CREATE RULE test_rule2 AS ON INSERT TO test_view2 DO ALSO INSERT INTO base_t2 VALUES (NEW.x, NEW.y, NEW.z);
INSERT INTO test_view2 VALUES (1, 2, 3), (DEFAULT, DEFAULT, 4), (5, DEFAULT, 6), (DEFAULT, 10, DEFAULT);

DROP TABLE IF EXISTS base_t3 CASCADE;
CREATE TABLE base_t3 (a INT DEFAULT 100, b INT DEFAULT 200);
CREATE VIEW test_view3 AS SELECT * FROM base_t3;
CREATE RULE test_rule3 AS ON INSERT TO test_view3 DO ALSO INSERT INTO base_t3 VALUES (NEW.a, NEW.b);
INSERT INTO test_view3 VALUES (10, DEFAULT), (DEFAULT, 20), (DEFAULT, DEFAULT), (50, 60);

DROP TABLE IF EXISTS base_t4 CASCADE;
CREATE TABLE base_t4 (col1 INT DEFAULT 1, col2 INT DEFAULT 2, col3 INT DEFAULT 3, col4 INT);
CREATE VIEW test_view4 AS SELECT * FROM base_t4;
CREATE RULE test_rule4 AS ON INSERT TO test_view4 DO INSTEAD INSERT INTO base_t4 VALUES (NEW.col1, NEW.col2, NEW.col3, NEW.col4);
INSERT INTO test_view4 VALUES (DEFAULT, DEFAULT, DEFAULT, 10), (11, DEFAULT, DEFAULT, 12), (DEFAULT, 22, DEFAULT, 23), (DEFAULT, DEFAULT, 33, 34);

DROP VIEW IF EXISTS test_view1 CASCADE;
DROP VIEW IF EXISTS test_view2 CASCADE;
DROP VIEW IF EXISTS test_view3 CASCADE;
DROP VIEW IF EXISTS test_view4 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP TABLE IF EXISTS base_t2 CASCADE;
DROP TABLE IF EXISTS base_t3 CASCADE;
DROP TABLE IF EXISTS base_t4 CASCADE;

-- ===== Test Case 22 (commit 122) =====
DROP TABLE IF EXISTS test_agg_ref CASCADE;
CREATE TABLE test_agg_ref (
    id int,
    val text,
    num numeric,
    data bytea,
    ts timestamp,
    jb jsonb
);

INSERT INTO test_agg_ref
SELECT
    i % 10,
    'text_val_' || i,
    (i * 1.5)::numeric,
    decode(repeat(to_hex(i), 4), 'hex'),
    '2024-01-01'::timestamp + (i || ' days')::interval,
    '{"key": "value_' || i || '"}'::jsonb
FROM generate_series(1, 2000) i;

SELECT max(val), sum(num), min(data), max(ts), max(jb) FROM test_agg_ref;

SELECT id, max(val), sum(num), max(data), max(jb) FROM test_agg_ref GROUP BY id;

SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;

EXPLAIN SELECT max(val), sum(num), max(data), max(jb) FROM test_agg_ref;
SELECT max(val), sum(num), max(data), max(jb) FROM test_agg_ref;

SELECT id, max(val) OVER (PARTITION BY id), sum(num) OVER (PARTITION BY id) FROM test_agg_ref LIMIT 10;

SELECT
    count(*),
    max(val),
    min(val),
    sum(num),
    avg(num),
    max(data),
    min(data),
    max(ts),
    min(ts),
    max(jb)
FROM test_agg_ref;

RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
RESET min_parallel_table_scan_size;

DROP TABLE IF EXISTS test_agg_ref CASCADE;

-- ===== Test Case 23 (commit 123) =====
DROP TABLE IF EXISTS test_hio_update CASCADE;
CREATE TABLE test_hio_update (id INT, val TEXT) WITH (fillfactor = 10);

INSERT INTO test_hio_update SELECT g, 'initial' FROM generate_series(1, 1000) g;

VACUUM test_hio_update;

UPDATE test_hio_update SET val = repeat('A', 500) WHERE id % 2 = 0;

DELETE FROM test_hio_update WHERE id % 3 = 0;

UPDATE test_hio_update SET val = repeat('B', 800) WHERE id % 5 = 0;

DROP TABLE IF EXISTS test_hio_update2 CASCADE;
CREATE TABLE test_hio_update2 (id INT, val TEXT, payload BYTEA) WITH (fillfactor = 10);

INSERT INTO test_hio_update2
SELECT g, 'test', decode(repeat(to_hex(g), 10), 'hex')
FROM generate_series(1, 500) g;

VACUUM test_hio_update2;

UPDATE test_hio_update2 SET payload = decode(repeat('FF', 200), 'hex') WHERE id % 2 = 0;

DROP TABLE IF EXISTS test_hio_update3 CASCADE;
CREATE TABLE test_hio_update3 (id INT PRIMARY KEY, data TEXT, large_payload TEXT) WITH (fillfactor = 10);

INSERT INTO test_hio_update3
SELECT g, 'data_' || g, repeat('payload', 50)
FROM generate_series(1, 300) g;

VACUUM test_hio_update3;

UPDATE test_hio_update3 SET large_payload = repeat('expanded', 200) WHERE id <= 50;

DROP TABLE IF EXISTS test_hio_update CASCADE;
DROP TABLE IF EXISTS test_hio_update2 CASCADE;
DROP TABLE IF EXISTS test_hio_update3 CASCADE;

-- ===== Test Case 24 (commit 124) =====
SELECT 1;

-- ===== Test Case 25 (commit 125) =====
CREATE TABLE session_cleanup_logs (session_id INT PRIMARY KEY, status TEXT);
INSERT INTO session_cleanup_logs VALUES (100, 'active');
VACUUM session_cleanup_logs;
BEGIN;
DELETE FROM session_cleanup_logs WHERE session_id = 100;
COMMIT;
DROP TABLE session_cleanup_logs;

CREATE TABLE device_registry (dev_code integer, dev_name text);
INSERT INTO device_registry VALUES (99, 'router');
DELETE FROM device_registry WHERE dev_code = 99;
DROP TABLE device_registry;

CREATE TABLE archive_metrics (metric_id integer, metric_val text);
INSERT INTO archive_metrics VALUES (50, 'cpu_load');
VACUUM archive_metrics;
DELETE FROM archive_metrics WHERE metric_id = 50;
DROP TABLE archive_metrics;

CREATE TABLE batch_queue (queue_id integer);
INSERT INTO batch_queue SELECT generate_series(1001,1010);
DELETE FROM batch_queue WHERE queue_id = 1005;
DROP TABLE batch_queue;

CREATE TABLE test_xmax_change (id INT PRIMARY KEY, data TEXT);
INSERT INTO test_xmax_change VALUES (1, 'initial');

BEGIN;
DELETE FROM test_xmax_change WHERE id = 1;
ROLLBACK;

VACUUM test_xmax_change;
DELETE FROM test_xmax_change WHERE id = 1;
COMMIT;

DROP TABLE test_xmax_change;

CREATE TABLE vm_variations (id INT PRIMARY KEY, val TEXT);
INSERT INTO vm_variations SELECT i, 'data' FROM generate_series(1, 20) i;

UPDATE vm_variations SET val = 'updated' WHERE id <= 10;
VACUUM vm_variations;
DELETE FROM vm_variations WHERE id IN (5, 15);

DROP TABLE vm_variations;

-- ===== Test Case 26 (commit 126) =====
DROP TABLE IF EXISTS test_shutdown_node CASCADE;
CREATE TABLE test_shutdown_node (id INT);
INSERT INTO test_shutdown_node SELECT generate_series(1, 10000);

SET max_parallel_workers_per_gather = 2;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;
SET force_parallel_mode = on;

EXPLAIN ANALYZE SELECT COUNT(*) FROM test_shutdown_node;

BEGIN;
DECLARE c_shutdown CURSOR FOR SELECT * FROM test_shutdown_node;
FETCH 10 FROM c_shutdown;
CLOSE c_shutdown;
COMMIT;

DROP TABLE IF EXISTS test_shutdown_node CASCADE;

-- ===== Test Case 27 (commit 127) =====
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
CREATE TABLE parent_tbl (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);

-- Create child with conflicting constraint name
CREATE TABLE child_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_conflict ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);
-- This should trigger ChooseConstraintName since my_fk_name already exists
ALTER TABLE parent_tbl ATTACH PARTITION child_conflict FOR VALUES FROM (1) TO (100);

-- Test with multiple foreign keys
DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;
CREATE TABLE ref_tbl2 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl2 (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk_parent_1 FOREIGN KEY (ref_id1) REFERENCES ref_tbl2(id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk_parent_2 FOREIGN KEY (ref_id2) REFERENCES ref_tbl2(id);

CREATE TABLE child_multi_fk (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
);
-- Create constraints with same names as parent
ALTER TABLE child_multi_fk ADD CONSTRAINT fk_parent_1 FOREIGN KEY (ref_id1) REFERENCES ref_tbl2(id);
ALTER TABLE child_multi_fk ADD CONSTRAINT fk_parent_2 FOREIGN KEY (ref_id2) REFERENCES ref_tbl2(id);

-- Attachment should resolve naming conflicts
ALTER TABLE parent_tbl2 ATTACH PARTITION child_multi_fk FOR VALUES FROM (1) TO (100);

-- Test no conflict scenario (pstrdup path)
DROP TABLE IF EXISTS parent_tbl3 CASCADE;
DROP TABLE IF EXISTS ref_tbl3 CASCADE;
CREATE TABLE ref_tbl3 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl3 (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl3 ADD CONSTRAINT parent_fk FOREIGN KEY (ref_id) REFERENCES ref_tbl3(id);

CREATE TABLE child_no_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_no_conflict ADD CONSTRAINT child_fk FOREIGN KEY (ref_id) REFERENCES ref_tbl3(id);
-- No conflict, should use pstrdup path
ALTER TABLE parent_tbl3 ATTACH PARTITION child_no_conflict FOR VALUES FROM (1) TO (100);

DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;
DROP TABLE IF EXISTS parent_tbl3 CASCADE;
DROP TABLE IF EXISTS ref_tbl3 CASCADE;

-- ===== Test Case 28 (commit 128) =====
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;
CREATE TABLE parent_idx_tbl (id INT, txt TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_idx_tbl_1 PARTITION OF parent_idx_tbl FOR VALUES FROM (1) TO (100);
CREATE TABLE child_idx_tbl_2 PARTITION OF parent_idx_tbl FOR VALUES FROM (100) TO (200);

INSERT INTO parent_idx_tbl VALUES (50, 'Hello'), (150, 'World');

CREATE INDEX child_idx_1 ON child_idx_tbl_1 (lower(txt)) WHERE id > 0;
CREATE INDEX parent_idx ON parent_idx_tbl (lower(txt)) WHERE id > 0;

DROP TABLE IF EXISTS parent_idx_tbl CASCADE;

-- ===== Test Case 29 (commit 129) =====
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner CASCADE;

CREATE TABLE t_outer (id int);
INSERT INTO t_outer VALUES (1);

CREATE TABLE t_inner (id int);
INSERT INTO t_inner VALUES (1);

-- The CAST to char(5000000) forces the planner to estimate an inner tupwidth of ~5000000.
-- Since work_mem is 64kB, hash_table_bytes will be ~131072, ensuring hash_table_bytes &lt;= bucket_size.
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(padding) FROM t_outer t1
LEFT JOIN (SELECT id, CAST(id::text AS char(5000000)) as padding FROM t_inner) t2
ON t1.id = t2.id;

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner CASCADE;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 30 (commit 129) =====
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner_wide CASCADE;

CREATE TABLE t_outer (id int);
INSERT INTO t_outer VALUES (1);

-- Create a table with max allowed char size (10MB) and disable autovacuum/analyze
CREATE TABLE t_inner_wide (
  id int,
  c1 char(10485760)
) WITH (autovacuum_enabled = false);

INSERT INTO t_inner_wide VALUES (1, 'a');

-- Perform left join to force Hash Join to put t_inner_wide into memory
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(c1) FROM t_outer t1
LEFT JOIN t_inner_wide t2 ON t1.id = t2.id;

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner_wide CASCADE;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 31 (commit 129) =====
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner_multi CASCADE;

CREATE TABLE t_outer (id int);
INSERT INTO t_outer VALUES (1);

CREATE TABLE t_inner_multi (
  id int,
  c1 char(200000),
  c2 char(200000),
  c3 char(200000),
  c4 char(200000),
  c5 char(200000)
) WITH (autovacuum_enabled = false);

INSERT INTO t_inner_multi VALUES (1, 'a', 'b', 'c', 'd', 'e');

-- Total inner row estimate will be ~1MB (1,000,000 bytes)
EXPLAIN (ANALYZE, COSTS OFF)
SELECT count(c1) FROM t_outer t1
LEFT JOIN t_inner_multi t2 ON t1.id = t2.id;

DROP TABLE IF EXISTS t_outer CASCADE;
DROP TABLE IF EXISTS t_inner_multi CASCADE;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 32 (commit 130) =====
SET debug_print_parse = on;

DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;
CREATE TABLE test_outfuncs_chk (a INT, CONSTRAINT chk_valid CHECK (a > 0));

ALTER TABLE test_outfuncs_chk ADD CONSTRAINT chk_not_valid CHECK (a < 100) NOT VALID;

SET debug_print_parse = off;
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;

-- ===== Test Case 33 (commit 131) =====
SELECT 1;

-- ===== Test Case 34 (commit 132) =====
DROP TABLE IF EXISTS t132_1, t132_2, t132_3 CASCADE;
CREATE TABLE t132_1 (id INT);
CREATE TABLE t132_2 (id INT);
CREATE TABLE t132_3 (id INT);
INSERT INTO t132_1 VALUES (1);
INSERT INTO t132_2 VALUES (1);
INSERT INTO t132_3 VALUES (1);

SELECT *
FROM t132_1
JOIN t132_2 ON t132_1.id = t132_2.id
FOR UPDATE OF t132_1;

SELECT *
FROM t132_1
JOIN t132_2 ON t132_1.id = t132_2.id
JOIN t132_3 AS unnamed_join ON t132_1.id = unnamed_join.id
FOR UPDATE OF unnamed_join;

DROP TABLE IF EXISTS t132_1, t132_2, t132_3 CASCADE;

-- ===== Test Case 35 (commit 133) =====
DROP TABLE IF EXISTS oid_grandchild CASCADE;
DROP TABLE IF EXISTS oid_child1 CASCADE;
DROP TABLE IF EXISTS oid_child2 CASCADE;
DROP TABLE IF EXISTS oid_base CASCADE;
DROP TYPE IF EXISTS oid_composite_type CASCADE;
DROP FUNCTION IF EXISTS oid_func_multi() CASCADE;

CREATE TABLE oid_base (id int PRIMARY KEY, val text);
CREATE TABLE oid_child1 (id int PRIMARY KEY REFERENCES oid_base(id), extra int);
CREATE TABLE oid_child2 (id int PRIMARY KEY REFERENCES oid_base(id), data text);
CREATE TABLE oid_grandchild (
    c1_id int REFERENCES oid_child1(id),
    c2_id int REFERENCES oid_child2(id),
    PRIMARY KEY (c1_id, c2_id)
);

CREATE TYPE oid_composite_type AS (a int, b text);
CREATE FUNCTION oid_func_multi() RETURNS SETOF oid_base AS $$
    SELECT * FROM oid_base;
$$ LANGUAGE SQL;

INSERT INTO oid_base SELECT g, 'v' || g FROM generate_series(1, 20) g;
INSERT INTO oid_child1 SELECT g, g*10 FROM generate_series(1, 10) g;
INSERT INTO oid_child2 SELECT g, 'd' || g FROM generate_series(1, 10) g;
INSERT INTO oid_grandchild SELECT g, g FROM generate_series(1, 5) g;

SELECT b.id, c1.extra, c2.data
FROM oid_base b
JOIN oid_child1 c1 ON b.id = c1.id
JOIN oid_child2 c2 ON b.id = c2.id
JOIN oid_grandchild gc ON c1.id = gc.c1_id AND c2.id = gc.c2_id;

SELECT * FROM oid_func_multi();

DROP TABLE IF EXISTS oid_grandchild CASCADE;
DROP TABLE IF EXISTS oid_child1 CASCADE;
DROP TABLE IF EXISTS oid_child2 CASCADE;
DROP TABLE IF EXISTS oid_base CASCADE;
DROP TYPE IF EXISTS oid_composite_type CASCADE;
DROP FUNCTION IF EXISTS oid_func_multi() CASCADE;

-- ===== Test Case 36 (commit 134) =====
SELECT 1;

-- ===== Test Case 37 (commit 135) =====
DROP TABLE IF EXISTS test_rule_t CASCADE;
CREATE TABLE test_rule_t (id INT);

-- Create set operation views with expression columns
CREATE VIEW v_setop_expr AS SELECT 1+1 AS a UNION SELECT 2+2 AS a;
CREATE VIEW v_setop_multi AS SELECT 1, 2 UNION SELECT 3, 4;
CREATE VIEW v_setop_nested AS (SELECT 1 AS x) INTERSECT (SELECT 2 AS x);
CREATE VIEW v_setop_except SELECT 5 AS y EXCEPT SELECT 6 AS y;

-- Deparse the setop queries
SELECT pg_get_viewdef('v_setop_expr'::regclass);
SELECT pg_get_viewdef('v_setop_multi'::regclass);
SELECT pg_get_viewdef('v_setop_nested'::regclass);
SELECT pg_get_viewdef('v_setop_except'::regclass);

-- Also test with rules that include set operations
CREATE VIEW v_rule_setop AS SELECT * FROM test_rule_t;
CREATE RULE r_ins_setop AS ON INSERT TO v_rule_setop DO INSTEAD
    SELECT * FROM (SELECT 1 AS id UNION SELECT 2 AS id) AS sub;

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'r_ins_setop';

DROP VIEW IF EXISTS v_setop_expr CASCADE;
DROP VIEW IF EXISTS v_setop_multi CASCADE;
DROP VIEW IF EXISTS v_setop_nested CASCADE;
DROP VIEW IF EXISTS v_setop_except CASCADE;
DROP VIEW IF EXISTS v_rule_setop CASCADE;
DROP TABLE IF EXISTS test_rule_t CASCADE;

-- ===== Test Case 38 (commit 136) =====
DROP OPERATOR CLASS IF EXISTS test_opclass_implicit USING btree CASCADE;
DROP OPERATOR FAMILY IF EXISTS test_opfam_explicit USING btree CASCADE;

CREATE OPERATOR FAMILY test_opfam_explicit USING btree;

CREATE OPERATOR CLASS test_opclass_implicit FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

DROP OPERATOR CLASS test_opclass_implicit USING btree CASCADE;
DROP OPERATOR FAMILY test_opfam_explicit USING btree CASCADE;

-- ===== Test Case 39 (commit 137) =====
DROP TABLE IF EXISTS zero_col_tab CASCADE;
CREATE TABLE zero_col_tab ();
INSERT INTO zero_col_tab DEFAULT VALUES;

CREATE OR REPLACE FUNCTION test_runner_137_1() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'SELECT (VALUES (zero_col_tab.*)) FROM zero_col_tab';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error handled: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

SELECT test_runner_137_1();

DROP FUNCTION test_runner_137_1();
DROP TABLE IF EXISTS zero_col_tab CASCADE;

-- ===== Test Case 40 (commit 138) =====
CREATE MATERIALIZED VIEW test_mv_138 AS SELECT 1 AS col;
REFRESH MATERIALIZED VIEW test_mv_138;
DROP MATERIALIZED VIEW test_mv_138;

-- ===== Test Case 41 (commit 139) =====
DROP TABLE IF EXISTS test_alter_normal CASCADE;
CREATE TABLE test_alter_normal (id INT, val text);
ALTER TABLE test_alter_normal ALTER COLUMN val TYPE varchar(100);
DROP TABLE IF EXISTS test_alter_normal CASCADE;

-- ===== Test Case 42 (commit 139) =====
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;
DROP TABLE IF EXISTS test_alter_identity CASCADE;

-- ===== Test Case 43 (commit 140) =====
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

-- ===== Test Case 44 (commit 140) =====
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

-- ===== Test Case 45 (commit 141) =====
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

INSERT INTO ri_parent VALUES (10, 'parent1'), (20, 'parent2');
INSERT INTO ri_child VALUES (5, 10, 'child_p1'), (55, 20, 'child_p2');
UPDATE ri_parent SET p_id = 11 WHERE p_id = 10;
UPDATE ri_child SET c_id = 60 WHERE c_id = 5;
DELETE FROM ri_parent WHERE p_id = 20;

DROP TABLE ri_child CASCADE;
DROP TABLE ri_parent CASCADE;

-- ===== Test Case 46 (commit 142) =====
CREATE VIEW joint_view_142 AS
  SELECT * FROM
    (SELECT 1 AS id) AS sq,
    (VALUES (2)) AS v(val);

SELECT pg_get_viewdef('joint_view_142'::regclass);

DROP VIEW joint_view_142;

-- ===== Test Case 47 (commit 143) =====
DROP TABLE IF EXISTS test_part_tbl CASCADE;
CREATE TABLE test_part_tbl (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_part_tbl_p1 PARTITION OF test_part_tbl FOR VALUES FROM (1) TO (100);

CREATE INDEX test_part_tbl_idx ON test_part_tbl (id);
DROP INDEX test_part_tbl_idx;

DROP TABLE IF EXISTS test_part_tbl CASCADE;

-- ===== Test Case 48 (commit 143) =====
DROP TABLE IF EXISTS mismatch_table CASCADE;
CREATE TABLE mismatch_table (id INT);

CREATE OR REPLACE FUNCTION test_runner_143_2() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'DROP INDEX mismatch_table;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

SELECT test_runner_143_2();

DROP FUNCTION test_runner_143_2();
DROP TABLE IF EXISTS mismatch_table CASCADE;

-- ===== Test Case 49 (commit 144) =====
DROP TABLE IF EXISTS test_startup_unlogged CASCADE;
CREATE UNLOGGED TABLE test_startup_unlogged (id INT PRIMARY KEY, val TEXT);

INSERT INTO test_startup_unlogged SELECT g, 'data_' || g FROM generate_series(1, 100) g;

CHECKPOINT;

UPDATE test_startup_unlogged SET val = 'updated' WHERE id <= 10;

SELECT count(*) FROM test_startup_unlogged;

DROP TABLE IF EXISTS test_wal_ops CASCADE;
CREATE TABLE test_wal_ops (id INT PRIMARY KEY, data TEXT);

INSERT INTO test_wal_ops VALUES (1, 'initial');
UPDATE test_wal_ops SET data = 'modified' WHERE id = 1;
DELETE FROM test_wal_ops WHERE id = 1;

CHECKPOINT;

DROP TABLE test_startup_unlogged CASCADE;
DROP TABLE test_wal_ops CASCADE;

-- ===== Test Case 50 (commit 145) =====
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

-- ===== Test Case 51 (commit 146) =====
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

-- ===== Test Case 52 (commit 146) =====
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

-- ===== Test Case 53 (commit 146) =====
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

-- ===== Test Case 54 (commit 146) =====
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

-- ===== Test Case 55 (commit 146) =====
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

-- ===== Test Case 56 (commit 146) =====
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

-- Helper function instead of DO block
CREATE OR REPLACE FUNCTION test_runner_146_bad_order() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'SELECT count(*) FROM v21_146_a AS a JOIN v21_146_b AS b ON a.id =# b.id;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected out of order error caught successfully: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Execution
SELECT test_runner_146_bad_order();

-- Teardown
DROP FUNCTION test_runner_146_bad_order();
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

-- ===== Test Case 57 (commit 147) =====
CREATE TABLE test_t1 (id INT NOT NULL);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

DROP TABLE test_t1;

-- ===== Test Case 58 (commit 148) =====
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

CREATE OR REPLACE FUNCTION generate_massive_subxacts(num_loops integer)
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

BEGIN;
SELECT generate_massive_subxacts(2500);
COMMIT;

DROP FUNCTION generate_massive_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;

-- ===== Test Case 59 (commit 149) =====
CREATE TABLE dummy_table (id INT, val TEXT);
CREATE TABLE dst_table (col dummy_table);
CREATE RULE r1 AS ON INSERT TO dummy_table DO INSTEAD
  INSERT INTO dst_table VALUES (NEW);
CREATE VIEW v_row_compare AS
  SELECT t_a.id FROM dummy_table t_a, dummy_table t_b
  WHERE ROW(t_a) > ROW(t_b);

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'r1';
SELECT pg_get_viewdef('v_row_compare'::regclass);

DROP VIEW v_row_compare;
DROP TABLE dummy_table, dst_table CASCADE;

-- ===== Test Case 60 (commit 150) =====
DROP TABLE IF EXISTS pt_normal CASCADE;
CREATE TABLE pt_normal (a int, b text) PARTITION BY RANGE (a);
CREATE TABLE pt_normal_p1 PARTITION OF pt_normal FOR VALUES FROM (1) TO (100);

ALTER TABLE pt_normal ALTER COLUMN b TYPE varchar(100);

DROP TABLE IF EXISTS pt_normal CASCADE;

-- ===== Test Case 61 (commit 150) =====
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

CREATE TABLE pt_dep_parent (id int, val text) PARTITION BY RANGE (id);
CREATE TABLE pt_dep_child (x pt_dep_parent);

ALTER TABLE pt_dep_parent ALTER COLUMN val TYPE varchar(100);

DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

