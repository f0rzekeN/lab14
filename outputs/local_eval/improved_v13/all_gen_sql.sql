\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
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

-- ===== Test Case 2 (commit 101) =====
-- View with no explicit alias on the function
CREATE VIEW vw_func_no_alias AS SELECT * FROM generate_series(5, 7);
SELECT pg_get_viewdef('vw_func_no_alias'::regclass);

-- Cleanup
DROP VIEW vw_func_no_alias CASCADE;

-- ===== Test Case 3 (commit 101) =====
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

-- ===== Test Case 4 (commit 101) =====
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

-- ===== Test Case 5 (commit 101) =====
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

-- ===== Test Case 6 (commit 102) =====
SELECT 1;

-- ===== Test Case 7 (commit 103) =====
SELECT 1;

-- ===== Test Case 8 (commit 104) =====
SELECT 1;

-- ===== Test Case 9 (commit 105) =====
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

-- ===== Test Case 10 (commit 106) =====
SET enable_hashagg = off;
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());
RESET enable_hashagg;

-- ===== Test Case 11 (commit 107) =====
DROP TABLE IF EXISTS test_opt CASCADE;
CREATE TABLE test_opt (id INT, val INT);
INSERT INTO test_opt VALUES (1, 10), (2, 20);

SELECT * FROM (SELECT * FROM test_opt) sub WHERE id = 1;
SELECT * FROM test_opt t1 WHERE EXISTS (SELECT 1 FROM test_opt t2 WHERE t1.id = t2.id);
SELECT * FROM (SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt) sub_union;
SELECT * FROM (SELECT * FROM (SELECT * FROM (SELECT * FROM test_opt) s1) s2) s3;

DROP TABLE IF EXISTS test_opt CASCADE;

-- ===== Test Case 12 (commit 108) =====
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

-- ===== Test Case 13 (commit 109) =====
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

-- ===== Test Case 14 (commit 110) =====
SELECT 1;

-- ===== Test Case 15 (commit 111) =====
SELECT 1;

-- ===== Test Case 16 (commit 112) =====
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

-- ===== Test Case 17 (commit 113) =====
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

-- ===== Test Case 18 (commit 114) =====
DROP TABLE IF EXISTS hash_split_test CASCADE;
CREATE TABLE hash_split_test (id INT);
CREATE INDEX hash_split_idx ON hash_split_test USING hash (id);

INSERT INTO hash_split_test SELECT generate_series(1, 50000);

DROP TABLE IF EXISTS hash_split_test CASCADE;

-- ===== Test Case 19 (commit 115) =====
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 20) AS g;

CHECKPOINT;
VACUUM (FREEZE) probe_115_visible;

UPDATE probe_115_visible SET payload = repeat('u', 100) WHERE id <= 5;
VACUUM probe_115_visible;

SELECT count(*) FROM probe_115_visible;

DROP TABLE IF EXISTS probe_115_visible CASCADE;

-- ===== Test Case 20 (commit 116) =====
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

-- ===== Test Case 21 (commit 117) =====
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

-- ===== Test Case 22 (commit 118) =====
-- Setup
DROP TABLE IF EXISTS test_t1_u118 CASCADE;
CREATE TABLE test_t1_u118 (id INT);

-- Execution
CREATE RULE "_RETURN" AS ON INSERT TO test_t1_u118 DO INSTEAD NOTHING;
CREATE RULE "_RETURN" AS ON UPDATE TO test_t1_u118 DO INSTEAD NOTHING;
CREATE RULE "_RETURN" AS ON DELETE TO test_t1_u118 DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_t1_u118 CASCADE;

-- ===== Test Case 23 (commit 118) =====
-- Setup
DROP VIEW IF EXISTS test_v2_u118 CASCADE;
DROP TABLE IF EXISTS test_t2_u118 CASCADE;
CREATE TABLE test_t2_u118 (id INT);
CREATE VIEW test_v2_u118 AS SELECT * FROM test_t2_u118;

-- Execution
CREATE OR REPLACE RULE "_RETURN" AS ON INSERT TO test_v2_u118 DO INSTEAD NOTHING;
CREATE OR REPLACE RULE "_RETURN" AS ON UPDATE TO test_v2_u118 DO INSTEAD NOTHING;
CREATE OR REPLACE RULE "_RETURN" AS ON DELETE TO test_v2_u118 DO INSTEAD NOTHING;

-- Teardown
DROP VIEW IF EXISTS test_v2_u118 CASCADE;
DROP TABLE IF EXISTS test_t2_u118 CASCADE;

-- ===== Test Case 24 (commit 119) =====
DROP TABLE IF EXISTS graph_nodes CASCADE;
CREATE TABLE graph_nodes(id int, parent int, label text);
INSERT INTO graph_nodes VALUES (1, NULL, 'root'), (2, 1, 'a');

CREATE VIEW v_row_expr_test AS
SELECT (ROW(id, label)).f1 AS field_val FROM graph_nodes;

SELECT pg_get_viewdef('v_row_expr_test'::regclass);

DROP VIEW v_row_expr_test;
DROP TABLE IF EXISTS graph_nodes CASCADE;

-- ===== Test Case 25 (commit 119) =====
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

-- ===== Test Case 26 (commit 120) =====
DROP VIEW IF EXISTS test_view1 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
CREATE TABLE base_t1 (a INT DEFAULT 100, b INT DEFAULT 200, c INT);
CREATE VIEW test_view1 AS SELECT * FROM base_t1;

CREATE RULE test_rule1 AS ON INSERT TO test_view1 DO ALSO INSERT INTO base_t1 VALUES (NEW.a, NEW.b, NEW.c);
INSERT INTO test_view1 VALUES (DEFAULT, DEFAULT, 1), (10, DEFAULT, 2), (DEFAULT, 20, 3);

DROP TABLE IF EXISTS base_t2 CASCADE;
CREATE TABLE base_t2 (x INT DEFAULT 42, y INT DEFAULT 50, z INT);
CREATE VIEW test_view2 AS SELECT * FROM base_t2;
CREATE RULE test_rule2 AS ON INSERT TO test_view2 DO ALSO INSERT INTO base_t2 VALUES (NEW.x, NEW.y, NEW.z);
INSERT INTO test_view2 VALUES (1, 2, 3), (DEFAULT, DEFAULT, 4), (5, DEFAULT, 6);

DROP TABLE IF EXISTS base_t3 CASCADE;
CREATE TABLE base_t3 (a INT DEFAULT 100, b INT DEFAULT 200);
CREATE VIEW test_view3 AS SELECT * FROM base_t3;
CREATE RULE test_rule3 AS ON INSERT TO test_view3 DO ALSO INSERT INTO base_t3 VALUES (NEW.a, NEW.b);
INSERT INTO test_view3 VALUES (10, DEFAULT), (DEFAULT, 20), (DEFAULT, DEFAULT);

DROP VIEW IF EXISTS test_view1 CASCADE;
DROP VIEW IF EXISTS test_view2 CASCADE;
DROP VIEW IF EXISTS test_view3 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP TABLE IF EXISTS base_t2 CASCADE;
DROP TABLE IF EXISTS base_t3 CASCADE;

-- ===== Test Case 27 (commit 121) =====
DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

CREATE TABLE test_self_fk (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk PRIMARY KEY (id),
    CONSTRAINT fk_self FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
) PARTITION BY RANGE (id);

CREATE TABLE test_self_fk_p1 PARTITION OF test_self_fk FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_fk_p2 PARTITION OF test_self_fk FOR VALUES FROM (100) TO (200);

CREATE TABLE test_self_fk_p3 (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk_p3 PRIMARY KEY (id),
    CONSTRAINT fk_self_p3 FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
);

ALTER TABLE test_self_fk ATTACH PARTITION test_self_fk_p3 FOR VALUES FROM (200) TO (300);
ALTER TABLE test_self_fk DETACH PARTITION test_self_fk_p3;

DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

-- ===== Test Case 28 (commit 122) =====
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
    jsonb_build_object('key', 'value_' || i)
FROM generate_series(1, 2000) i;

SELECT max(val), sum(num), max(data::text), max(ts) FROM test_agg_ref;

SELECT id, max(val), sum(num), max(data::text) FROM test_agg_ref GROUP BY id;

SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;

EXPLAIN SELECT max(val), sum(num), max(data::text) FROM test_agg_ref;
SELECT max(val), sum(num), max(data::text) FROM test_agg_ref;

SELECT id, max(val) OVER (PARTITION BY id), sum(num) OVER (PARTITION BY id) FROM test_agg_ref LIMIT 10;

SELECT
    count(*),
    max(val),
    min(val),
    sum(num),
    avg(num),
    max(data::text),
    min(data::text),
    max(ts),
    min(ts)
FROM test_agg_ref;

RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
RESET min_parallel_table_scan_size;

DROP TABLE IF EXISTS test_agg_ref CASCADE;

-- ===== Test Case 29 (commit 123) =====
DROP TABLE IF EXISTS h123_concurrent_full CASCADE;
CREATE TABLE h123_concurrent_full (
    id INT PRIMARY KEY,
    data TEXT
) WITH (fillfactor=100);

INSERT INTO h123_concurrent_full
SELECT g, repeat('x', 80)
FROM generate_series(1, 500) AS g;

VACUUM (FREEZE, ANALYZE) h123_concurrent_full;

UPDATE h123_concurrent_full
SET data = repeat('grow1', 200)
WHERE id BETWEEN 1 AND 100;

UPDATE h123_concurrent_full
SET data = repeat('grow2', 300)
WHERE id BETWEEN 101 AND 200;

VACUUM h123_concurrent_full;
UPDATE h123_concurrent_full
SET data = repeat('grow3', 400)
WHERE id BETWEEN 201 AND 300;

VACUUM h123_concurrent_full;
UPDATE h123_concurrent_full
SET data = repeat('grow4', 500)
WHERE id BETWEEN 301 AND 400;

VACUUM h123_concurrent_full;
UPDATE h123_concurrent_full
SET data = repeat('huge', 800)
WHERE id BETWEEN 401 AND 500;

DROP TABLE h123_concurrent_full;

-- ===== Test Case 30 (commit 123) =====
DROP TABLE IF EXISTS h123_multi_col CASCADE;
CREATE TABLE h123_multi_col (
    id INT PRIMARY KEY,
    col1 TEXT,
    col2 TEXT,
    col3 TEXT,
    col4 TEXT
) WITH (fillfactor=100);

INSERT INTO h123_multi_col
SELECT g,
       repeat('a', 50),
       NULL,
       NULL,
       NULL
FROM generate_series(1, 300) AS g;

VACUUM (FREEZE) h123_multi_col;

UPDATE h123_multi_col SET col2 = repeat('b', 100) WHERE id <= 75;
VACUUM h123_multi_col;
UPDATE h123_multi_col SET col3 = repeat('c', 150) WHERE id BETWEEN 76 AND 150;
VACUUM h123_multi_col;
UPDATE h123_multi_col SET col4 = repeat('d', 200) WHERE id BETWEEN 151 AND 225;
VACUUM h123_multi_col;
UPDATE h123_multi_col SET col1 = repeat('e', 250) WHERE id BETWEEN 226 AND 300;

DROP TABLE h123_multi_col;

-- ===== Test Case 31 (commit 123) =====
DROP TABLE IF EXISTS h123_hot CASCADE;
CREATE TABLE h123_hot (
    id INT,
    version INT,
    data TEXT,
    PRIMARY KEY (id, version)
) WITH (fillfactor=100);

INSERT INTO h123_hot
SELECT g % 100, g, repeat('v', 60)
FROM generate_series(1, 400) AS g;

VACUUM (FREEZE) h123_hot;

UPDATE h123_hot SET data = repeat('new1', 120) WHERE id < 30;
VACUUM h123_hot;
UPDATE h123_hot SET data = repeat('new2', 180) WHERE id BETWEEN 30 AND 60;
VACUUM h123_hot;
UPDATE h123_hot SET data = repeat('new3', 240) WHERE id BETWEEN 61 AND 90;

DROP TABLE h123_hot;

-- ===== Test Case 32 (commit 123) =====
DROP TABLE IF EXISTS h123_pattern CASCADE;
CREATE TABLE h123_pattern (
    id INT PRIMARY KEY,
    payload TEXT,
    extra BYTEA
) WITH (fillfactor=100);

INSERT INTO h123_pattern
SELECT g,
       repeat('data', 20),
       decode(repeat(to_hex(g), 50), 'hex')
FROM generate_series(1, 250) AS g;

-- Round 1
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range1', 50) WHERE id BETWEEN 1 AND 40;

-- Round 2
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range2', 100) WHERE id BETWEEN 41 AND 80;

-- Round 3
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range3', 150) WHERE id BETWEEN 81 AND 120;
UPDATE h123_pattern SET extra = decode(repeat('FF', 100), 'hex') WHERE id BETWEEN 81 AND 120;

-- Round 4
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range4', 200) WHERE id BETWEEN 121 AND 160;

-- Round 5
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range5', 250) WHERE id BETWEEN 161 AND 200;
UPDATE h123_pattern SET extra = decode(repeat('AA', 150), 'hex') WHERE id BETWEEN 161 AND 200;

-- Round 6
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range6', 300) WHERE id BETWEEN 201 AND 240;

DROP TABLE h123_pattern;

-- ===== Test Case 33 (commit 123) =====
DROP TABLE IF EXISTS h123_extreme CASCADE;
CREATE TABLE h123_extreme (
    id INT PRIMARY KEY,
    chunk TEXT DEFAULT repeat('initial', 30)
) WITH (fillfactor=10);

INSERT INTO h123_extreme SELECT generate_series(1, 200);

VACUUM h123_extreme;
UPDATE h123_extreme SET chunk = repeat('cycle1', 100);

VACUUM h123_extreme;
UPDATE h123_extreme SET chunk = repeat('cycle2', 150);

VACUUM h123_extreme;
UPDATE h123_extreme SET chunk = repeat('cycle3', 200);

DROP TABLE h123_extreme;

-- ===== Test Case 34 (commit 124) =====
SELECT 1;

-- ===== Test Case 35 (commit 125) =====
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

-- ===== Test Case 36 (commit 126) =====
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

-- ===== Test Case 37 (commit 127) =====
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
CREATE TABLE parent_tbl (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);

CREATE TABLE child_no_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE parent_tbl ATTACH PARTITION child_no_conflict FOR VALUES FROM (1) TO (100);

CREATE TABLE child_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_conflict ADD CONSTRAINT my_fk_name CHECK (id > 0);
ALTER TABLE parent_tbl ATTACH PARTITION child_conflict FOR VALUES FROM (100) TO (200);

DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;
CREATE TABLE ref_tbl2 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl2 (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk1_name FOREIGN KEY (ref_id1) REFERENCES ref_tbl2(id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk2_name FOREIGN KEY (ref_id2) REFERENCES ref_tbl2(id);

CREATE TABLE child_multi_conflict (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
);
ALTER TABLE child_multi_conflict ADD CONSTRAINT fk1_name CHECK (id > 0);
ALTER TABLE parent_tbl2 ATTACH PARTITION child_multi_conflict FOR VALUES FROM (1) TO (100);

DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;

-- ===== Test Case 38 (commit 127) =====
DROP TABLE IF EXISTS parent_tbl_127 CASCADE;
DROP TABLE IF EXISTS ref_tbl_127 CASCADE;
CREATE TABLE ref_tbl_127 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl_127 (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);

-- Add FK constraint on parent
ALTER TABLE parent_tbl_127 ADD CONSTRAINT my_unique_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl_127(id);

-- Create a partition WITHOUT any constraint named "my_unique_fk_name"
-- This should trigger the else branch: fkconstraint->conname = pstrdup(NameStr(constrForm->conname))
CREATE TABLE child_no_conflict_127 (id INT PRIMARY KEY, ref_id INT);

-- Attach partition - no name conflict, so else branch should be taken
ALTER TABLE parent_tbl_127 ATTACH PARTITION child_no_conflict_127 FOR VALUES FROM (1) TO (100);

DROP TABLE IF EXISTS parent_tbl_127 CASCADE;
DROP TABLE IF EXISTS ref_tbl_127 CASCADE;

-- ===== Test Case 39 (commit 128) =====
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;
CREATE TABLE parent_idx_tbl (id INT, txt TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_idx_tbl_1 PARTITION OF parent_idx_tbl FOR VALUES FROM (1) TO (100);
CREATE TABLE child_idx_tbl_2 PARTITION OF parent_idx_tbl FOR VALUES FROM (100) TO (200);

INSERT INTO parent_idx_tbl VALUES (50, 'Hello'), (150, 'World');

CREATE INDEX child_idx_1 ON child_idx_tbl_1 (lower(txt)) WHERE id > 0;
CREATE INDEX parent_idx ON parent_idx_tbl (lower(txt)) WHERE id > 0;

DROP TABLE IF EXISTS parent_idx_tbl CASCADE;

-- ===== Test Case 40 (commit 129) =====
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

-- ===== Test Case 41 (commit 129) =====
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

-- ===== Test Case 42 (commit 129) =====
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

-- ===== Test Case 43 (commit 129) =====
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '1GB';

DROP TABLE IF EXISTS t_outer_129 CASCADE;
DROP TABLE IF EXISTS t_inner_129 CASCADE;

CREATE TABLE t_outer_129 (id int);
INSERT INTO t_outer_129 VALUES (1);

CREATE TABLE t_inner_129 (id int, val text);
INSERT INTO t_inner_129 VALUES (1, 'normal_value');

-- With large work_mem and normal row width, hash_table_bytes will be much larger than bucket_size
-- This triggers the else branch: sbuckets = pg_nextpower2_size_t(hash_table_bytes / bucket_size)
EXPLAIN (ANALYZE, COSTS OFF)
SELECT * FROM t_outer_129 t1
INNER JOIN t_inner_129 t2 ON t1.id = t2.id;

DROP TABLE IF EXISTS t_outer_129 CASCADE;
DROP TABLE IF EXISTS t_inner_129 CASCADE;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- ===== Test Case 44 (commit 130) =====
SET debug_print_parse = on;

DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;
CREATE TABLE test_outfuncs_chk (a INT, CONSTRAINT chk_valid CHECK (a > 0));

ALTER TABLE test_outfuncs_chk ADD CONSTRAINT chk_not_valid CHECK (a < 100) NOT VALID;

SET debug_print_parse = off;
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;

-- ===== Test Case 45 (commit 131) =====
SELECT 1;

-- ===== Test Case 46 (commit 132) =====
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

-- ===== Test Case 47 (commit 133) =====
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

-- ===== Test Case 48 (commit 134) =====
SELECT 1;

-- ===== Test Case 49 (commit 135) =====
DROP TABLE IF EXISTS test_rule_t CASCADE;
CREATE TABLE test_rule_t (id INT);

CREATE VIEW test_rule_v_setop AS SELECT 1+1 AS a UNION SELECT 2+2 AS a;
CREATE VIEW test_rule_v_union_all AS SELECT 1 UNION ALL SELECT 2;
CREATE VIEW test_rule_v_intersect AS (SELECT 3) INTERSECT (SELECT 4);
CREATE VIEW test_rule_v_except AS SELECT 5 EXCEPT SELECT 6;
CREATE VIEW test_rule_v_multi_setop AS (SELECT 1 AS x) UNION (SELECT 2) UNION (SELECT 3);
CREATE VIEW test_rule_v_complex_setop AS (SELECT 1 AS col) UNION (SELECT 2) INTERSECT (SELECT 3);

CREATE VIEW test_rule_v_dml AS SELECT * FROM test_rule_t;
CREATE RULE r_ins AS ON INSERT TO test_rule_v_dml DO INSTEAD INSERT INTO test_rule_t VALUES (NEW.id) RETURNING 1+1;
CREATE RULE r_upd AS ON UPDATE TO test_rule_v_dml DO INSTEAD UPDATE test_rule_t SET id = NEW.id RETURNING 1+1;
CREATE RULE r_del AS ON DELETE TO test_rule_v_dml DO INSTEAD DELETE FROM test_rule_t RETURNING 1+1;

SELECT pg_get_viewdef('test_rule_v_setop'::regclass);
SELECT pg_get_viewdef('test_rule_v_union_all'::regclass);
SELECT pg_get_viewdef('test_rule_v_intersect'::regclass);
SELECT pg_get_viewdef('test_rule_v_except'::regclass);
SELECT pg_get_viewdef('test_rule_v_multi_setop'::regclass);
SELECT pg_get_viewdef('test_rule_v_complex_setop'::regclass);
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename IN ('r_ins', 'r_upd', 'r_del');

DROP VIEW IF EXISTS test_rule_v_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_union_all CASCADE;
DROP VIEW IF EXISTS test_rule_v_intersect CASCADE;
DROP VIEW IF EXISTS test_rule_v_except CASCADE;
DROP VIEW IF EXISTS test_rule_v_multi_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_complex_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_dml CASCADE;
DROP TABLE IF EXISTS test_rule_t CASCADE;

-- ===== Test Case 50 (commit 136) =====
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

-- ===== Test Case 51 (commit 137) =====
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

-- ===== Test Case 52 (commit 138) =====
CREATE MATERIALIZED VIEW test_mv_138 AS SELECT 1 AS col;
REFRESH MATERIALIZED VIEW test_mv_138;
DROP MATERIALIZED VIEW test_mv_138;

-- ===== Test Case 53 (commit 139) =====
DROP TABLE IF EXISTS test_alter_normal CASCADE;
CREATE TABLE test_alter_normal (id INT, val text);
ALTER TABLE test_alter_normal ALTER COLUMN val TYPE varchar(100);
DROP TABLE IF EXISTS test_alter_normal CASCADE;

-- ===== Test Case 54 (commit 139) =====
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;
DROP TABLE IF EXISTS test_alter_identity CASCADE;

-- ===== Test Case 55 (commit 140) =====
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

-- ===== Test Case 56 (commit 140) =====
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

-- ===== Test Case 57 (commit 141) =====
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

-- ===== Test Case 58 (commit 142) =====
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

-- ===== Test Case 59 (commit 142) =====
-- Setup: View with VALUES in FROM clause triggers RTE_VALUES path
DROP VIEW IF EXISTS val_view CASCADE;
CREATE VIEW val_view AS
SELECT * FROM (VALUES (1, 'a'), (2, 'b')) AS v(c1, c2);

-- Execution: pg_get_viewdef triggers get_from_clause_item -> RTE_VALUES alias
SELECT pg_get_viewdef('val_view'::regclass);

-- Teardown
DROP VIEW IF EXISTS val_view CASCADE;

-- ===== Test Case 60 (commit 143) =====
DROP TABLE IF EXISTS test_part_tbl CASCADE;
CREATE TABLE test_part_tbl (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_part_tbl_p1 PARTITION OF test_part_tbl FOR VALUES FROM (1) TO (100);

CREATE INDEX test_part_tbl_idx ON test_part_tbl (id);
DROP INDEX test_part_tbl_idx;

DROP TABLE IF EXISTS test_part_tbl CASCADE;

-- ===== Test Case 61 (commit 143) =====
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

-- ===== Test Case 62 (commit 144) =====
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

-- ===== Test Case 63 (commit 145) =====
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

-- ===== Test Case 64 (commit 146) =====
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

-- ===== Test Case 65 (commit 146) =====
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

-- ===== Test Case 66 (commit 146) =====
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

-- ===== Test Case 67 (commit 146) =====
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

-- ===== Test Case 68 (commit 146) =====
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

-- ===== Test Case 69 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS merge_order_a CASCADE;
DROP TABLE IF EXISTS merge_order_b CASCADE;

CREATE TABLE merge_order_a (id INT);
CREATE TABLE merge_order_b (id INT, sort_order INT);

INSERT INTO merge_order_a SELECT i FROM generate_series(1, 5) AS g(i);
INSERT INTO merge_order_b VALUES (1, 5), (2, 4), (3, 3), (4, 2), (5, 1);

-- Try to create a scenario that might confuse merge join ordering
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;

-- This might trigger different code paths in merge join
SELECT * FROM
    (SELECT * FROM merge_order_a ORDER BY id DESC) a
JOIN merge_order_b ON a.id = merge_order_b.id;

-- Teardown
DROP TABLE IF EXISTS merge_order_a CASCADE;
DROP TABLE IF EXISTS merge_order_b CASCADE;
RESET enable_hashjoin;
RESET enable_nestloop;

-- ===== Test Case 70 (commit 146) =====
-- Setup
DROP TABLE IF EXISTS v21_146_a CASCADE;
DROP TABLE IF EXISTS v21_146_b CASCADE;
DROP OPERATOR CLASS IF EXISTS v21_146_bad_ops USING btree CASCADE;
DROP OPERATOR FAMILY IF EXISTS v21_146_bad_family USING btree CASCADE;

-- Create comparison function without custom GUC dependency
CREATE FUNCTION v21_146_cmp(integer, integer) RETURNS integer
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
BEGIN
  -- Use modulo to create non-deterministic comparison
  RETURN CASE WHEN $1 = $2 THEN 0
             WHEN ($1 + $2) % 3 = 0 THEN -1
             ELSE 1 END;
END;
$$;

CREATE FUNCTION v21_146_lt(integer, integer) RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 < $2 $$;

CREATE FUNCTION v21_146_le(integer, integer) RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 <= $2 $$;

CREATE FUNCTION v21_146_eq(integer, integer) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE STRICT AS $$ BEGIN RETURN $1 = $2; END; $$;

CREATE FUNCTION v21_146_ge(integer, integer) RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 >= $2 $$;

CREATE FUNCTION v21_146_gt(integer, integer) RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 > $2 $$;

-- Create operators
CREATE OPERATOR <# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_lt);
CREATE OPERATOR <=# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_le);
CREATE OPERATOR =# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_eq, COMMUTATOR='=#', MERGES);
CREATE OPERATOR >=# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_ge);
CREATE OPERATOR ># (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_gt);

-- Create operator family and class
CREATE OPERATOR FAMILY v21_146_bad_family USING btree;
CREATE OPERATOR CLASS v21_146_bad_ops FOR TYPE integer USING btree FAMILY v21_146_bad_family AS
  OPERATOR 1 <#,
  OPERATOR 2 <=#,
  OPERATOR 3 =#,
  OPERATOR 4 >=#,
  OPERATOR 5 >#,
  FUNCTION 1 v21_146_cmp(integer, integer);

-- Create test tables
CREATE TABLE v21_146_a (id integer);
CREATE TABLE v21_146_b (id integer);
INSERT INTO v21_146_a SELECT i FROM generate_series(1, 100) AS g(i);
INSERT INTO v21_146_b SELECT i FROM generate_series(1, 100) AS g(i);

-- Create index with the custom operator class
CREATE INDEX v21_146_b_bad_idx ON v21_146_b (id v21_146_bad_ops);
ANALYZE v21_146_a;
ANALYZE v21_146_b;

-- Try to trigger merge join error
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;

-- Helper function to attempt the problematic query
CREATE OR REPLACE FUNCTION test_runner_146_bad_order() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'SELECT count(*) FROM v21_146_a AS a JOIN v21_146_b AS b ON a.id =# b.id;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected out of order error: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Execution
SELECT test_runner_146_bad_order();

-- Teardown
DROP FUNCTION test_runner_146_bad_order();
RESET enable_hashjoin;
RESET enable_nestloop;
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

-- ===== Test Case 71 (commit 146) =====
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

-- ===== Test Case 72 (commit 147) =====
CREATE TABLE test_t1 (id INT NOT NULL);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

DROP TABLE test_t1;

-- ===== Test Case 73 (commit 148) =====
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

-- ===== Test Case 74 (commit 149) =====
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

-- ===== Test Case 75 (commit 150) =====
DROP TABLE IF EXISTS pt_normal CASCADE;
CREATE TABLE pt_normal (a int, b text) PARTITION BY RANGE (a);
CREATE TABLE pt_normal_p1 PARTITION OF pt_normal FOR VALUES FROM (1) TO (100);

ALTER TABLE pt_normal ALTER COLUMN b TYPE varchar(100);

DROP TABLE IF EXISTS pt_normal CASCADE;

-- ===== Test Case 76 (commit 150) =====
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

CREATE TABLE pt_dep_parent (id int, val text) PARTITION BY RANGE (id);
CREATE TABLE pt_dep_child (x pt_dep_parent);

ALTER TABLE pt_dep_parent ALTER COLUMN val TYPE varchar(100);

DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

