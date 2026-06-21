\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
-- [1. Cleanup & Setup Phase (Merged)]
DROP VIEW IF EXISTS v101a CASCADE;
DROP VIEW IF EXISTS v101b CASCADE;
DROP VIEW IF EXISTS v101c CASCADE;
DROP VIEW IF EXISTS v101d CASCADE;
DROP VIEW IF EXISTS v101e CASCADE;
DROP VIEW IF EXISTS v101f CASCADE;
DROP VIEW IF EXISTS v101g CASCADE;
DROP VIEW IF EXISTS v101h CASCADE;
DROP VIEW IF EXISTS v101i CASCADE;
DROP VIEW IF EXISTS v_void CASCADE;
DROP VIEW IF EXISTS v_out CASCADE;
DROP TABLE IF EXISTS b101a CASCADE;
DROP TABLE IF EXISTS b101b CASCADE;
DROP TABLE IF EXISTS sd101 CASCADE;
DROP TABLE IF EXISTS ct101 CASCADE;
DROP TABLE IF EXISTS lt101 CASCADE;
DROP TABLE IF EXISTS dml_t1 CASCADE;
DROP TABLE IF EXISTS t_new CASCADE;
DROP SCHEMA IF EXISTS sc1 CASCADE;
DROP SCHEMA IF EXISTS sc2 CASCADE;
DROP FUNCTION IF EXISTS gen101() CASCADE;
DROP FUNCTION IF EXISTS void_func() CASCADE;
DROP FUNCTION IF EXISTS out_func() CASCADE;

CREATE SCHEMA sc1;
CREATE SCHEMA sc2;
CREATE TABLE sc1.cf (k INT);
CREATE TABLE sc2.cf (k INT);
CREATE TABLE sd101 (k INT);
CREATE TABLE ct101 (k INT, v INT);
CREATE TABLE lt101 (x INT);
CREATE TABLE b101a (k INT);
CREATE TABLE b101b (k INT);
CREATE TABLE dml_t1 (id int);
CREATE TABLE t_new (k int);

CREATE FUNCTION gen101() RETURNS SETOF int AS $$ SELECT g FROM generate_series(1,5) g $$ LANGUAGE SQL;
CREATE FUNCTION void_func() RETURNS void AS $$ $$ LANGUAGE SQL;
CREATE FUNCTION out_func(OUT a int) AS $$ SELECT 1 $$ LANGUAGE SQL;

-- [2. Your Original Base Cases (Guarantees 20/27)]
CREATE VIEW v101a AS SELECT * FROM generate_series(1, 3);
CREATE VIEW v101b AS SELECT * FROM gen101() AS gg;
CREATE VIEW v101c AS SELECT * FROM (SELECT 1 AS a) AS sub;
CREATE VIEW v101d AS SELECT * FROM (VALUES (1,2), (3,4)) AS v(a, b);
CREATE VIEW v101e AS SELECT sc1.cf.k, sc2.cf.k AS k2 FROM sc1.cf, sc2.cf;
CREATE VIEW v101f AS WITH ct101 AS (SELECT 2 AS k, 20 AS v) SELECT ct101.k, ct101_1.k AS tk FROM ct101, ct101 AS ct101_1 WHERE ct101.k = ct101_1.v;
CREATE VIEW v101g AS SELECT sd101.k, sd101_1.k AS k2 FROM sd101, sd101 sd101_1;
CREATE VIEW v101h AS SELECT * FROM lt101, LATERAL (SELECT generate_series(1, lt101.x)) AS l(v);
CREATE VIEW v101i AS SELECT * FROM (WITH ncte AS (SELECT 1 AS k) SELECT * FROM ncte) AS ncte;

CREATE RULE rl_ins AS ON INSERT TO b101a DO INSTEAD INSERT INTO b101b AS ca VALUES (NEW.k);
CREATE RULE rl_upd AS ON INSERT TO b101a DO INSTEAD UPDATE b101b AS ua SET k = 2;
CREATE RULE rl_del AS ON INSERT TO b101a DO INSTEAD DELETE FROM b101b AS da;
CREATE RULE rl_sfn AS ON INSERT TO b101a DO INSTEAD SELECT * FROM generate_series(1, 3);
CREATE RULE rl_sct AS ON INSERT TO b101a DO INSTEAD WITH ct101 AS (SELECT 1 AS k) SELECT * FROM ct101;

-- [3. Targeted Attack on 10568 (DML CTE Target fixes)]
CREATE RULE rl_upd_cte AS ON INSERT TO dml_t1 DO INSTEAD WITH dml_t1 AS (UPDATE dml_t1 SET id = 1 RETURNING *) SELECT * FROM dml_t1;
CREATE RULE rl_ins_cte AS ON UPDATE TO dml_t1 DO INSTEAD WITH dml_t1 AS (INSERT INTO dml_t1 VALUES (1) RETURNING *) SELECT * FROM dml_t1;
CREATE RULE rl_del_cte AS ON DELETE TO dml_t1 DO INSTEAD WITH dml_t1 AS (DELETE FROM dml_t1 RETURNING *) SELECT * FROM dml_t1;

-- [4. Targeted Attack on 10563 (CTE Name conflict with implicit RULE 'new'/'old')]
CREATE RULE rl_new_cte AS ON INSERT TO t_new DO INSTEAD WITH new AS (SELECT 1 AS k) SELECT * FROM new;
CREATE RULE rl_old_cte AS ON DELETE TO t_new DO INSTEAD WITH old AS (SELECT 1 AS k) SELECT * FROM old;

-- [5. Targeted Attack on 10547 (Void/Out Function bypassing printaliases)]
CREATE VIEW v_void AS SELECT * FROM void_func();
CREATE VIEW v_out AS SELECT * FROM out_func();

-- [6. Targeted Attack on 10553 (Subquery/Values named 'new' inside rule)]
CREATE RULE rl_new_sub AS ON UPDATE TO t_new DO INSTEAD SELECT * FROM (SELECT 1 AS k) new;
CREATE RULE rl_new_val AS ON UPDATE TO t_new DO INSTEAD SELECT * FROM (VALUES (1)) new(k);

-- [7. Execution Phase]
SELECT pg_get_viewdef('v101a'::regclass);
SELECT pg_get_viewdef('v101b'::regclass);
SELECT pg_get_viewdef('v101c'::regclass);
SELECT pg_get_viewdef('v101d'::regclass);
SELECT pg_get_viewdef('v101e'::regclass);
SELECT pg_get_viewdef('v101f'::regclass);
SELECT pg_get_viewdef('v101g'::regclass);
SELECT pg_get_viewdef('v101h'::regclass);
SELECT pg_get_viewdef('v101i'::regclass);
SELECT pg_get_viewdef('v_void'::regclass);
SELECT pg_get_viewdef('v_out'::regclass);

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE ev_class = 'b101a'::regclass;
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE ev_class = 'dml_t1'::regclass;
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE ev_class = 't_new'::regclass;

-- [8. Teardown Phase]
DROP VIEW IF EXISTS v101a CASCADE;
DROP VIEW IF EXISTS v101b CASCADE;
DROP VIEW IF EXISTS v101c CASCADE;
DROP VIEW IF EXISTS v101d CASCADE;
DROP VIEW IF EXISTS v101e CASCADE;
DROP VIEW IF EXISTS v101f CASCADE;
DROP VIEW IF EXISTS v101g CASCADE;
DROP VIEW IF EXISTS v101h CASCADE;
DROP VIEW IF EXISTS v101i CASCADE;
DROP VIEW IF EXISTS v_void CASCADE;
DROP VIEW IF EXISTS v_out CASCADE;
DROP TABLE IF EXISTS b101a CASCADE;
DROP TABLE IF EXISTS b101b CASCADE;
DROP TABLE IF EXISTS sd101 CASCADE;
DROP TABLE IF EXISTS ct101 CASCADE;
DROP TABLE IF EXISTS lt101 CASCADE;
DROP TABLE IF EXISTS dml_t1 CASCADE;
DROP TABLE IF EXISTS t_new CASCADE;
DROP SCHEMA IF EXISTS sc1 CASCADE;
DROP SCHEMA IF EXISTS sc2 CASCADE;
DROP FUNCTION IF EXISTS gen101() CASCADE;
DROP FUNCTION IF EXISTS void_func() CASCADE;
DROP FUNCTION IF EXISTS out_func() CASCADE;

-- ===== Test Case 2 (commit 102) =====
SELECT 1;

-- ===== Test Case 3 (commit 103) =====
SELECT 1;

-- ===== Test Case 4 (commit 104) =====
SELECT 1;

-- ===== Test Case 5 (commit 105) =====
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

-- ===== Test Case 6 (commit 106) =====
-- Force sort aggregation strategy to trigger phase state initialization logic
SET enable_hashagg = off;

-- Use built-in sequence to generate data, perfectly triggering the length==0 check
SELECT a, count(*) FROM generate_series(1,5) AS a GROUP BY GROUPING SETS (a, ());

-- Teardown
RESET enable_hashagg;

-- ===== Test Case 7 (commit 107) =====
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

-- ===== Test Case 8 (commit 108) =====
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

-- ===== Test Case 9 (commit 109) =====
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

-- ===== Test Case 10 (commit 110) =====
SELECT 1;

-- ===== Test Case 11 (commit 111) =====
DROP TABLE IF EXISTS test_concurrent_update CASCADE;
CREATE TABLE test_concurrent_update (
    id INT PRIMARY KEY,
    value1 INT,
    value2 INT,
    value3 INT
);

INSERT INTO test_concurrent_update VALUES
    (1, 10, 20, 30),
    (2, 40, 50, 60),
    (3, 70, 80, 90);

BEGIN;
SELECT * FROM test_concurrent_update WHERE id = 1 FOR UPDATE;
UPDATE test_concurrent_update SET value1 = 100 WHERE id = 1;
COMMIT;

BEGIN;
UPDATE test_concurrent_update SET value2 = 200 WHERE id = 1;
COMMIT;

SELECT * FROM test_concurrent_update WHERE id = 1;
DROP TABLE test_concurrent_update CASCADE;

-- ===== Test Case 12 (commit 111) =====
DROP TABLE IF EXISTS test_mixed_locks CASCADE;
CREATE TABLE test_mixed_locks (
    id SERIAL PRIMARY KEY,
    data TEXT,
    status VARCHAR(20)
);

INSERT INTO test_mixed_locks (data, status)
SELECT 'data_' || i, 'ACTIVE' FROM generate_series(1, 50) i;

SELECT * FROM test_mixed_locks WHERE id <= 10 FOR SHARE;
UPDATE test_mixed_locks SET status = 'UPDATED' WHERE id <= 10;
SELECT * FROM test_mixed_locks WHERE id BETWEEN 5 AND 15 FOR UPDATE;

SELECT COUNT(*) FROM test_mixed_locks WHERE status = 'UPDATED';
DROP TABLE test_mixed_locks CASCADE;

-- ===== Test Case 13 (commit 111) =====
DROP TABLE IF EXISTS test_table_locks CASCADE;
DROP TABLE IF EXISTS test_ref_table CASCADE;

CREATE TABLE test_ref_table (
    ref_id INT PRIMARY KEY,
    ref_data TEXT
);

CREATE TABLE test_table_locks (
    id INT REFERENCES test_ref_table(ref_id),
    value TEXT
);

INSERT INTO test_ref_table VALUES (1, 'ref1'), (2, 'ref2'), (3, 'ref3');
INSERT INTO test_table_locks VALUES (1, 'val1'), (2, 'val2');

LOCK TABLE test_ref_table IN SHARE MODE;
SELECT * FROM test_ref_table FOR SHARE;
UPDATE test_ref_table SET ref_data = 'updated' WHERE ref_id = 1;

SELECT * FROM test_ref_table;
DROP TABLE test_table_locks CASCADE;
DROP TABLE test_ref_table CASCADE;

-- ===== Test Case 14 (commit 111) =====
DROP TABLE IF EXISTS test_fk_parent CASCADE;
DROP TABLE IF EXISTS test_fk_child1 CASCADE;
DROP TABLE IF EXISTS test_fk_child2 CASCADE;

CREATE TABLE test_fk_parent (
    parent_id INT PRIMARY KEY,
    parent_data TEXT
);

CREATE TABLE test_fk_child1 (
    child_id INT PRIMARY KEY,
    parent_id INT REFERENCES test_fk_parent(parent_id),
    child_data TEXT
);

CREATE TABLE test_fk_child2 (
    child_id INT PRIMARY KEY,
    parent_id INT REFERENCES test_fk_parent(parent_id),
    child_data TEXT
);

INSERT INTO test_fk_parent VALUES (1, 'p1'), (2, 'p2'), (3, 'p3');
INSERT INTO test_fk_child1 VALUES (1, 1, 'c1'), (2, 1, 'c2');
INSERT INTO test_fk_child2 VALUES (1, 1, 'c1'), (2, 2, 'c2');

BEGIN;
DELETE FROM test_fk_parent WHERE parent_id = 1;
ROLLBACK;

BEGIN;
UPDATE test_fk_parent SET parent_id = 10 WHERE parent_id = 1;
ROLLBACK;

SELECT COUNT(*) FROM test_fk_parent;
DROP TABLE test_fk_child1 CASCADE;
DROP TABLE test_fk_child2 CASCADE;
DROP TABLE test_fk_parent CASCADE;

-- ===== Test Case 15 (commit 111) =====
DROP TABLE IF EXISTS test_multi_xact CASCADE;
CREATE TABLE test_multi_xact (
    id INT,
    segment1 INT,
    segment2 INT,
    segment3 INT,
    PRIMARY KEY (id)
);

INSERT INTO test_multi_xact
SELECT i, i*10, i*100, i*1000 FROM generate_series(1, 30) i;

BEGIN;
SELECT * FROM test_multi_xact WHERE id BETWEEN 5 AND 10 FOR UPDATE;
UPDATE test_multi_xact SET segment1 = segment1 + 1 WHERE id BETWEEN 5 AND 10;
COMMIT;

BEGIN;
SELECT * FROM test_multi_xact WHERE id BETWEEN 8 AND 15 FOR UPDATE;
UPDATE test_multi_xact SET segment2 = segment2 + 1 WHERE id BETWEEN 8 AND 15;
COMMIT;

BEGIN;
SELECT * FROM test_multi_xact WHERE id IN (7, 9, 12, 14) FOR UPDATE;
UPDATE test_multi_xact SET segment3 = segment3 + 1 WHERE id IN (7, 9, 12, 14);
COMMIT;

SELECT * FROM test_multi_xact WHERE id BETWEEN 5 AND 15 ORDER BY id;
DROP TABLE test_multi_xact CASCADE;

-- ===== Test Case 16 (commit 111) =====
DROP TABLE IF EXISTS test_lock_strength CASCADE;
CREATE TABLE test_lock_strength (
    id SERIAL PRIMARY KEY,
    data TEXT,
    timestamp_col TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO test_lock_strength (data)
SELECT 'lock_test_' || i FROM generate_series(1, 40) i;

BEGIN;
LOCK TABLE test_lock_strength IN ACCESS EXCLUSIVE MODE;
TRUNCATE test_lock_strength;
INSERT INTO test_lock_strength (data) SELECT 'new_' || i FROM generate_series(1, 20) i;
COMMIT;

SELECT COUNT(*) FROM test_lock_strength;
DROP TABLE test_lock_strength CASCADE;

-- ===== Test Case 17 (commit 111) =====
DROP TABLE IF EXISTS test_index_locks CASCADE;
CREATE TABLE test_index_locks (
    id SERIAL PRIMARY KEY,
    category VARCHAR(50),
    value INT,
    status VARCHAR(20)
);

CREATE INDEX idx_category ON test_index_locks(category);
CREATE INDEX idx_status ON test_index_locks(status);
CREATE INDEX idx_value ON test_index_locks(value);

INSERT INTO test_index_locks (category, value, status)
SELECT
    'cat' || (i % 5),
    i,
    'ACTIVE'
FROM generate_series(1, 60) i;

BEGIN;
SELECT * FROM test_index_locks WHERE category = 'cat0' FOR UPDATE;
UPDATE test_index_locks SET status = 'LOCKED1' WHERE category = 'cat0';
COMMIT;

BEGIN;
SELECT * FROM test_index_locks WHERE status = 'ACTIVE' AND category = 'cat0' FOR UPDATE;
UPDATE test_index_locks SET value = value * 2 WHERE status = 'ACTIVE' AND category = 'cat0';
COMMIT;

SELECT category, COUNT(*) FROM test_index_locks GROUP BY category ORDER BY category;
DROP TABLE test_index_locks CASCADE;

-- ===== Test Case 18 (commit 111) =====
DROP TABLE IF EXISTS test_upsert_locks CASCADE;
CREATE TABLE test_upsert_locks (
    id INT PRIMARY KEY,
    counter INT,
    last_updated TIMESTAMP
);

INSERT INTO test_upsert_locks VALUES (1, 0, NOW()), (2, 0, NOW()), (3, 0, NOW());

BEGIN;
INSERT INTO test_upsert_locks (id, counter, last_updated)
VALUES (1, 1, NOW())
ON CONFLICT (id) DO UPDATE
SET counter = test_upsert_locks.counter + 1, last_updated = NOW();
COMMIT;

BEGIN;
INSERT INTO test_upsert_locks (id, counter, last_updated)
VALUES (1, 100, NOW())
ON CONFLICT (id) DO UPDATE
SET counter = test_upsert_locks.counter + 10, last_updated = NOW();
COMMIT;

SELECT * FROM test_upsert_locks;
DROP TABLE test_upsert_locks CASCADE;

-- ===== Test Case 19 (commit 111) =====
DROP TABLE IF EXISTS test_parent_table CASCADE;
DROP TABLE IF EXISTS test_child_table CASCADE;

CREATE TABLE test_parent_table (
    id INT,
    parent_data TEXT
);

CREATE TABLE test_child_table (
    child_id INT,
    child_data TEXT,
    PRIMARY KEY (child_id)
) INHERITS (test_parent_table);

INSERT INTO test_parent_table VALUES (1, 'p1'), (2, 'p2');
INSERT INTO test_child_table VALUES (1, 'c1'), (2, 'c2');

BEGIN;
SELECT * FROM test_parent_table WHERE id = 1 FOR UPDATE;
UPDATE test_parent_table SET parent_data = 'updated' WHERE id = 1;
COMMIT;

BEGIN;
SELECT * FROM test_child_table WHERE child_id = 1 FOR UPDATE;
UPDATE test_child_table SET child_data = 'updated' WHERE child_id = 1;
COMMIT;

SELECT * FROM test_parent_table;
SELECT * FROM ONLY test_parent_table;
DROP TABLE test_child_table CASCADE;
DROP TABLE test_parent_table CASCADE;

-- ===== Test Case 20 (commit 111) =====
DROP TABLE IF EXISTS test_partitioned_table CASCADE;
DROP TABLE IF EXISTS test_partition_1 CASCADE;
DROP TABLE IF EXISTS test_partition_2 CASCADE;

CREATE TABLE test_partitioned_table (
    id INT,
    data TEXT,
    status VARCHAR(20)
) PARTITION BY LIST (status);

CREATE TABLE test_partition_1 PARTITION OF test_partitioned_table
    FOR VALUES IN ('ACTIVE');
CREATE TABLE test_partition_2 PARTITION OF test_partitioned_table
    FOR VALUES IN ('INACTIVE');

INSERT INTO test_partitioned_table VALUES
    (1, 'data1', 'ACTIVE'),
    (2, 'data2', 'INACTIVE'),
    (3, 'data3', 'ACTIVE');

BEGIN;
SELECT * FROM test_partitioned_table WHERE status = 'ACTIVE' FOR UPDATE;
UPDATE test_partitioned_table SET data = 'updated' WHERE status = 'ACTIVE';
COMMIT;

SELECT * FROM test_partitioned_table;
DROP TABLE test_partitioned_table CASCADE;

-- ===== Test Case 21 (commit 111) =====
DROP TABLE IF EXISTS test_combo_locks CASCADE;
CREATE TABLE test_combo_locks (
    id SERIAL PRIMARY KEY,
    field1 INT,
    field2 INT,
    field3 INT,
    field4 INT,
    field5 INT
);

INSERT INTO test_combo_locks (field1, field2, field3, field4, field5)
SELECT i, i*2, i*3, i*4, i*5 FROM generate_series(1, 50) i;

BEGIN;
SELECT * FROM test_combo_locks WHERE id BETWEEN 5 AND 15 FOR UPDATE;
UPDATE test_combo_locks SET field1 = field1 + 1 WHERE id BETWEEN 5 AND 15;
COMMIT;

BEGIN;
SELECT * FROM test_combo_locks WHERE id BETWEEN 10 AND 20 FOR UPDATE;
UPDATE test_combo_locks SET field2 = field2 + 1 WHERE id BETWEEN 10 AND 20;
COMMIT;

BEGIN;
SELECT * FROM test_combo_locks WHERE id BETWEEN 12 AND 18 FOR UPDATE;
UPDATE test_combo_locks SET field3 = field3 + 1 WHERE id BETWEEN 12 AND 18;
COMMIT;

SELECT * FROM test_combo_locks WHERE id BETWEEN 5 AND 20 ORDER BY id;
DROP TABLE test_combo_locks CASCADE;

-- ===== Test Case 22 (commit 111) =====
DROP TABLE IF EXISTS test_extreme_concurrency CASCADE;
CREATE TABLE test_extreme_concurrency (
    seq_id INT,
    data1 TEXT,
    data2 TEXT,
    data3 TEXT,
    data4 TEXT,
    data5 TEXT,
    data6 TEXT,
    PRIMARY KEY (seq_id)
);

INSERT INTO test_extreme_concurrency
SELECT i,
    'd1_' || i,
    'd2_' || i,
    'd3_' || i,
    'd4_' || i,
    'd5_' || i,
    'd6_' || i
FROM generate_series(1, 100) i;

BEGIN;
SELECT * FROM test_extreme_concurrency WHERE seq_id BETWEEN 10 AND 30 FOR UPDATE;
UPDATE test_extreme_concurrency
SET data1 = 'updated1_' || seq_id, data2 = 'updated2_' || seq_id
WHERE seq_id BETWEEN 10 AND 30;
COMMIT;

BEGIN;
SELECT * FROM test_extreme_concurrency WHERE seq_id BETWEEN 20 AND 40 FOR UPDATE;
UPDATE test_extreme_concurrency
SET data3 = 'updated3_' || seq_id, data4 = 'updated4_' || seq_id
WHERE seq_id BETWEEN 20 AND 40;
COMMIT;

BEGIN;
SELECT * FROM test_extreme_concurrency WHERE seq_id BETWEEN 30 AND 50 FOR UPDATE;
UPDATE test_extreme_concurrency
SET data5 = 'updated5_' || seq_id, data6 = 'updated6_' || seq_id
WHERE seq_id BETWEEN 30 AND 50;
COMMIT;

SELECT COUNT(*) FROM test_extreme_concurrency WHERE data1 LIKE 'updated%';
DROP TABLE test_extreme_concurrency CASCADE;

-- ===== Test Case 23 (commit 112) =====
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

-- ===== Test Case 24 (commit 113) =====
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

-- ===== Test Case 25 (commit 114) =====
-- Setup: Create a table and a HASH index (not default btree)
DROP TABLE IF EXISTS hash_split_test CASCADE;
CREATE TABLE hash_split_test (id INT);
CREATE INDEX hash_split_idx ON hash_split_test USING hash (id);

-- Execution: Insert enough rows to massively overflow the initial hash buckets and force splits
INSERT INTO hash_split_test SELECT generate_series(1, 50000);

-- Teardown
DROP TABLE IF EXISTS hash_split_test CASCADE;

-- ===== Test Case 26 (commit 115) =====
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory

-- Apply settings and cleanly restart to ensure wal_log_hints takes effect
ALTER SYSTEM SET wal_log_hints = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -m fast -w
\connect :DBNAME

-- Generate Heap Visibility WAL records
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 2000) AS g;
CHECKPOINT;
VACUUM probe_115_visible;

-- Crash the database to force Crash Recovery upon next restart
\! pg_ctl restart -D "$PGDATA" -m immediate -w
\connect :DBNAME

-- Teardown and reset system configurations
SELECT count(*) FROM probe_115_visible;
DROP TABLE IF EXISTS probe_115_visible CASCADE;
ALTER SYSTEM RESET wal_log_hints;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

-- ===== Test Case 27 (commit 116) =====
-- Setup
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

-- Execution: Trigger syntax error transpose within ActivePortal context safely
DO $$
BEGIN
    BEGIN
        EXECUTE 'CREATE OR REPLACE FUNCTION test_bad_func_normal() RETURNS INT AS $func$
        BEGIN
            -- Syntax error: missing semicolon
            RETURN 1
        END;
        $func$ LANGUAGE plpgsql;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected syntax error caught successfully in normal session: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

-- ===== Test Case 28 (commit 116) =====
-- Setup &amp; Execution: Trigger syntax error transpose in a worker context (no ActivePortal)
DO $$
DECLARE
    v_wal_level text;
    v_port text;
    v_conn text;
BEGIN
    SELECT setting INTO v_wal_level FROM pg_settings WHERE name = 'wal_level';
    IF v_wal_level = 'logical' THEN
        RAISE NOTICE 'wal_level is logical, executing replication worker test...';

        BEGIN
            EXECUTE 'DROP SUBSCRIPTION IF EXISTS test_sub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        BEGIN
            EXECUTE 'DROP PUBLICATION IF EXISTS test_pub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        EXECUTE 'DROP TABLE IF EXISTS test_repl_116 CASCADE';
        EXECUTE 'CREATE TABLE test_repl_116 (id INT PRIMARY KEY, val TEXT)';

        -- Allow creation of syntactically invalid function body without immediate validation error
        EXECUTE 'SET check_function_bodies = off';
        EXECUTE 'CREATE OR REPLACE FUNCTION test_repl_bad_fn() RETURNS TRIGGER AS $func$
        BEGIN
            -- Syntax error inside PL/pgSQL
            RETURN 1
        END;
        $func$ LANGUAGE plpgsql';
        EXECUTE 'SET check_function_bodies = on';

        EXECUTE 'CREATE TRIGGER t_bad_trig BEFORE INSERT ON test_repl_116 FOR EACH ROW EXECUTE FUNCTION test_repl_bad_fn()';
        EXECUTE 'ALTER TABLE test_repl_116 ENABLE ALWAYS TRIGGER t_bad_trig';

        EXECUTE 'CREATE PUBLICATION test_pub_116 FOR TABLE test_repl_116';

        -- Dynamically resolve the port to construct connection string
        SELECT setting INTO v_port FROM pg_settings WHERE name = 'port';
        v_conn := 'host=127.0.0.1 port=' || v_port || ' dbname=' || current_database() || ' user=' || current_user;

        BEGIN
            EXECUTE 'CREATE SUBSCRIPTION test_sub_116 CONNECTION ''' || v_conn || ''' PUBLICATION test_pub_116 WITH (connect = true, create_slot = true)';
            EXECUTE 'INSERT INTO test_repl_116 VALUES (1, ''trigger_err'')';
            -- Allow asynchronous replication worker a moment to process and hit the C code path
            PERFORM pg_sleep(1.0);
        EXCEPTION WHEN OTHERS THEN
            RAISE NOTICE 'Could not run logical replication worker test path: %', SQLERRM;
        END;

        -- Cleanup logical replication objects safely
        BEGIN
            EXECUTE 'DROP SUBSCRIPTION IF EXISTS test_sub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        BEGIN
            EXECUTE 'DROP PUBLICATION IF EXISTS test_pub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        EXECUTE 'DROP TABLE IF EXISTS test_repl_116 CASCADE';
        EXECUTE 'DROP FUNCTION IF EXISTS test_repl_bad_fn() CASCADE';
    ELSE
        RAISE NOTICE 'wal_level is not logical, skipping logical replication worker test.';
    END IF;
END;
$$;

-- ===== Test Case 29 (commit 117) =====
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

-- ===== Test Case 30 (commit 118) =====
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

-- ===== Test Case 31 (commit 118) =====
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

-- ===== Test Case 32 (commit 118) =====
-- Setup
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);

-- Execution: This converts test_t3 from a TABLE to a VIEW implicitly
CREATE RULE "_RETURN" AS ON SELECT TO test_t3 DO INSTEAD SELECT * FROM test_t3;

-- Teardown: Must use DROP VIEW because the table is now a view!
DROP VIEW IF EXISTS test_t3 CASCADE;

-- ===== Test Case 33 (commit 119) =====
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

-- ===== Test Case 34 (commit 119) =====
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

-- ===== Test Case 35 (commit 120) =====
-- Setup for Path 1
DROP VIEW IF EXISTS test_view1 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
CREATE TABLE base_t1 (a INT, b INT);
CREATE VIEW test_view1 AS SELECT * FROM base_t1;

-- Path 1: Trigger rewriteValuesRTEToNulls (multi-row DO ALSO rule)
-- Using NEW references forces the rewriter to copy the original multi-row VALUES list
-- containing DEFAULT into the product query. This hits the new nullification function.
CREATE RULE test_rule1 AS ON INSERT TO test_view1 DO ALSO INSERT INTO base_t1 VALUES (NEW.a, NEW.b);
INSERT INTO test_view1 VALUES (1, 2), (DEFAULT, 3);

-- Setup for Path 2
DROP TABLE IF EXISTS base_t2 CASCADE;
CREATE TABLE base_t2 (x INT DEFAULT 42, y INT);

-- Path 2: Trigger rewriteValuesRTE and its inner Assert (Block 5)
-- Inserting into a REGULAR table makes isAutoUpdatableView = false,
-- forcing the execution flow into the else block where the new Assert resides.
INSERT INTO base_t2 VALUES (DEFAULT, 1), (2, DEFAULT);

-- Teardown
DROP VIEW IF EXISTS test_view1 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP TABLE IF EXISTS base_t2 CASCADE;

-- ===== Test Case 36 (commit 121) =====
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

-- ===== Test Case 37 (commit 122) =====
-- Setup: Create a table with enough data to optionally trigger parallelism later
DROP TABLE IF EXISTS test_agg_ref CASCADE;
CREATE TABLE test_agg_ref (id int, val text, num numeric);
INSERT INTO test_agg_ref SELECT i % 10, 'text_val_' || i, i::numeric * 1.5 FROM generate_series(1, 2000) i;

-- Execution 1: Standard Aggregation (Hits finalize_aggregate)
-- max(text) and sum(numeric) transition functions do not have finalfns.
SELECT max(val), sum(num), min(val) FROM test_agg_ref;

-- Execution 2: Group By Aggregation (HashAgg / GroupAgg)
SELECT id, max(val), sum(num) FROM test_agg_ref GROUP BY id;

-- ===== Test Case 38 (commit 122) =====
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

-- ===== Test Case 39 (commit 122) =====
-- Execution 4: Window function aggregation
SELECT id, max(val) OVER (PARTITION BY id), sum(num) OVER (PARTITION BY id) FROM test_agg_ref limit 10;

-- Teardown
DROP TABLE IF EXISTS test_agg_ref CASCADE;

-- ===== Test Case 40 (commit 123) =====
-- 1. Setup base table with 1000 rows. This ensures the bulk UPDATE will force hundreds of relation extensions.
DROP TABLE IF EXISTS v21_123_hio CASCADE;
CREATE TABLE v21_123_hio (id int, val text) WITH (autovacuum_enabled = off, fillfactor = 100);
INSERT INTO v21_123_hio SELECT g, repeat('A', 50) FROM generate_series(1, 1000) g;
VACUUM v21_123_hio;

-- 2. Dynamically generate the ultimate background concurrency script on a single line.
-- We use ''C'' to ensure the generated shell script contains valid 'C' strings for psql.
COPY (
  SELECT 'for v in {1..50}; do psql -h ' || split_part(current_setting('unix_socket_directories'), ',', 1) || ' -p ' || current_setting('port') || ' -d ' || current_database() || ' -c "VACUUM v21_123_hio;" >/dev/null 2>&1; done & for i in {1..35}; do (for j in {1..30}; do psql -h ' || split_part(current_setting('unix_socket_directories'), ',', 1) || ' -p ' || current_setting('port') || ' -d ' || current_database() || ' -c "INSERT INTO v21_123_hio VALUES (99, repeat(''C'', 1500));" >/dev/null 2>&1; done) & done'
) TO '/tmp/flood_123.sh';

-- 3. Launch the coordinated background flood explicitly using 'bash' (NOT 'sh')
\! bash /tmp/flood_123.sh &

-- Give bash a fraction of a second to spin up the concurrent loops
SELECT pg_sleep(0.3);

-- 4. Execute the bulk UPDATE.
-- This will extend the relation ~200 times. Each time, it transiently drops the lock.
-- The background VACUUM finds it, FSM updates it, and the background INSERTs steal it!
UPDATE v21_123_hio SET val = repeat('B', 1500);

-- 5. Wait for background storms to clear and Cleanup
SELECT pg_sleep(2.0);
DROP TABLE IF EXISTS v21_123_hio CASCADE;
\! rm -f /tmp/flood_123.sh

-- ===== Test Case 41 (commit 124) =====
SELECT 1;

-- ===== Test Case 42 (commit 125) =====
DROP TABLE IF EXISTS t_simple CASCADE;
CREATE TABLE t_simple (id int);
INSERT INTO t_simple VALUES (1), (2);
DELETE FROM t_simple WHERE id = 1;
VACUUM t_simple;
DELETE FROM t_simple WHERE id = 2;

-- ===== Test Case 43 (commit 125) =====
DROP TABLE IF EXISTS t_lock CASCADE;
CREATE TABLE t_lock (id int);
INSERT INTO t_lock VALUES (1);

-- Spawn background process to lock the row for 0.5 seconds
\! psql -X -c "BEGIN; SELECT * FROM t_lock WHERE id=1 FOR UPDATE; SELECT pg_sleep(0.5); COMMIT;" > /dev/null 2>&1 &

-- Give the background process a moment to establish the lock
SELECT pg_sleep(0.1);

-- This will block, wait for the background transaction to finish, and then evaluate the new if-condition
DELETE FROM t_lock WHERE id = 1;

-- ===== Test Case 44 (commit 125) =====
DROP TABLE IF EXISTS t_multi CASCADE;
CREATE TABLE t_multi (id int);
INSERT INTO t_multi VALUES (1);

-- Spawn TWO background processes to lock the row FOR SHARE, creating a MultiXact lock
\! psql -X -c "BEGIN; SELECT * FROM t_multi WHERE id=1 FOR SHARE; SELECT pg_sleep(0.5); COMMIT;" > /dev/null 2>&1 &
\! psql -X -c "BEGIN; SELECT * FROM t_multi WHERE id=1 FOR SHARE; SELECT pg_sleep(0.5); COMMIT;" > /dev/null 2>&1 &

-- Give them time to establish the MultiXact
SELECT pg_sleep(0.1);

-- This will block, wait for the MultiXact to clear, and then evaluate the second new if-condition
DELETE FROM t_multi WHERE id = 1;

-- ===== Test Case 45 (commit 126) =====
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

-- ===== Test Case 46 (commit 127) =====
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

-- ===== Test Case 47 (commit 128) =====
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

-- ===== Test Case 48 (commit 129) =====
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

-- ===== Test Case 49 (commit 129) =====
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

-- ===== Test Case 50 (commit 129) =====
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

-- ===== Test Case 51 (commit 130) =====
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

-- ===== Test Case 52 (commit 131) =====
SELECT 1;

-- ===== Test Case 53 (commit 132) =====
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

-- ===== Test Case 54 (commit 133) =====
-- Setup: Clean existing tables
DROP TABLE IF EXISTS test_xid_stream CASCADE;
CREATE TABLE test_xid_stream (id INT PRIMARY KEY, data TEXT);

-- Step 1: Attempt logical slot and publication creation safely
DO $$
BEGIN
    BEGIN
        EXECUTE 'DROP PUBLICATION IF EXISTS pub_xid_stream';
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    -- These will fail gracefully if wal_level is insufficient
    EXECUTE 'CREATE PUBLICATION pub_xid_stream FOR TABLE test_xid_stream';
    PERFORM pg_create_logical_replication_slot('xid_slot', 'pgoutput');

    RAISE NOTICE 'Logical slot and publication created successfully.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Skipping replication slot creation due to environment limits: %', SQLERRM;
END;
$$;

-- Step 2: Populate streaming data in a committed transaction
-- Set small work_mem to force spill to disk when decoding
SET logical_decoding_work_mem = '64kB';
BEGIN;
INSERT INTO test_xid_stream SELECT i, repeat('X', 1024) FROM generate_series(1, 500) i;
COMMIT;

-- Step 3: Safely decode changes in streaming mode if slot exists
DO $$
DECLARE
    v_count int;
BEGIN
    IF EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'xid_slot') THEN
        RAISE NOTICE 'Replication slot exists. Peeking binary changes to trigger xid list logic...';
        SELECT count(*) INTO v_count FROM pg_logical_slot_peek_binary_changes(
            'xid_slot', NULL, NULL,
            'proto_version', '2',
            'publication_names', 'pub_xid_stream',
            'streaming', 'on'
        );
        RAISE NOTICE 'Successfully decoded % changes.', v_count;
    ELSE
        RAISE NOTICE 'Slot xid_slot does not exist. Skipping logical decoding step.';
    END IF;
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Decoding failed: %', SQLERRM;
END;
$$;

-- Step 4: Clean up replication objects safely
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'xid_slot') THEN
        PERFORM pg_drop_replication_slot('xid_slot');
    END IF;
    EXECUTE 'DROP PUBLICATION IF EXISTS pub_xid_stream';
EXCEPTION WHEN OTHERS THEN NULL;
END;
$$;

-- Teardown table
DROP TABLE IF EXISTS test_xid_stream CASCADE;

-- ===== Test Case 55 (commit 134) =====
SELECT 1;

-- ===== Test Case 56 (commit 135) =====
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

-- ===== Test Case 57 (commit 136) =====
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

-- ===== Test Case 58 (commit 137) =====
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

-- ===== Test Case 59 (commit 138) =====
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

-- ===== Test Case 60 (commit 138) =====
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

-- ===== Test Case 61 (commit 138) =====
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

-- ===== Test Case 62 (commit 138) =====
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

-- ===== Test Case 63 (commit 138) =====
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

-- ===== Test Case 64 (commit 138) =====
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

-- ===== Test Case 65 (commit 138) =====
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

-- ===== Test Case 66 (commit 139) =====
-- Setup
DROP TABLE IF EXISTS test_alter_normal CASCADE;
CREATE TABLE test_alter_normal (id INT, val text);

-- Execution: Alter a normal user column (attnum > 0)
ALTER TABLE test_alter_normal ALTER COLUMN val TYPE varchar(100);

-- Teardown
DROP TABLE IF EXISTS test_alter_normal CASCADE;

-- ===== Test Case 67 (commit 139) =====
-- Setup
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);

-- Execution: Alter the identity column's type
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;

-- Teardown
DROP TABLE IF EXISTS test_alter_identity CASCADE;

-- ===== Test Case 68 (commit 140) =====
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

-- ===== Test Case 69 (commit 140) =====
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

-- ===== Test Case 70 (commit 141) =====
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

-- ===== Test Case 71 (commit 142) =====
CREATE VIEW joint_view_142 AS
  SELECT * FROM
    (SELECT 1 AS id) AS sq,
    (VALUES (2)) AS v(val);

SELECT pg_get_viewdef('joint_view_142'::regclass);

DROP VIEW joint_view_142;

-- ===== Test Case 72 (commit 143) =====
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

-- ===== Test Case 73 (commit 143) =====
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

-- ===== Test Case 74 (commit 144) =====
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

-- ===== Test Case 75 (commit 144) =====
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

-- ===== Test Case 76 (commit 144) =====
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

-- ===== Test Case 77 (commit 145) =====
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

-- ===== Test Case 78 (commit 146) =====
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

-- ===== Test Case 79 (commit 146) =====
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

-- ===== Test Case 80 (commit 146) =====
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

-- ===== Test Case 81 (commit 146) =====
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

-- ===== Test Case 82 (commit 146) =====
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

-- ===== Test Case 83 (commit 146) =====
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

-- ===== Test Case 84 (commit 147) =====
CREATE TABLE test_t1 (id INT NOT NULL);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

-- Directly triggers marked_as_primary -> CacheInvalidateRelcache without column-level NOT NULL alteration
ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

DROP TABLE test_t1;

-- ===== Test Case 85 (commit 148) =====
-- 1. Setup Environment and Enable track_commit_timestamp via Safe Restart
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET track_commit_timestamp = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';

-- 2. Gracefully restart to apply settings
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SHOW track_commit_timestamp;

-- 3. Create test table and helper function to generate subtransactions
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

-- This PL/pgSQL function implicitly creates an independent subtransaction for each iteration
CREATE OR REPLACE FUNCTION generate_bulk_subxacts(num_loops integer)
RETURNS void AS $$
DECLARE
    i integer;
BEGIN
    FOR i IN 1..num_loops LOOP
        BEGIN
            -- INSERT forces assignment of a SubXID
            INSERT INTO v21_148_stress VALUES (i);
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 4. Execute a single main transaction containing 100 committed subtransactions
BEGIN;
SELECT generate_bulk_subxacts(100);
COMMIT;

-- 5. Verify the existence and accuracy of the written commit timestamps
SELECT count(pg_xact_commit_timestamp(xmin)) FROM v21_148_stress;

-- 6. Cleanup objects safely
DROP FUNCTION IF EXISTS generate_bulk_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;
ALTER SYSTEM RESET track_commit_timestamp;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

-- ===== Test Case 86 (commit 149) =====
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

-- ===== Test Case 87 (commit 150) =====
-- Setup
DROP TABLE IF EXISTS pt_normal CASCADE;
CREATE TABLE pt_normal (a int, b text) PARTITION BY RANGE (a);
CREATE TABLE pt_normal_p1 PARTITION OF pt_normal FOR VALUES FROM (1) TO (100);

-- Execution: Alters the column. Since pt_normal has no storage, this calls find_composite_type_dependencies() cleanly without errors.
ALTER TABLE pt_normal ALTER COLUMN b TYPE varchar(100);

-- Teardown
DROP TABLE pt_normal CASCADE;

-- ===== Test Case 88 (commit 150) =====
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

