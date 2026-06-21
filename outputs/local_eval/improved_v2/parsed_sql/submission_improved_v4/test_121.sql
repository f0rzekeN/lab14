-- ===== Commit 121 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_self_ref_part CASCADE;
CREATE TABLE test_self_ref_part (
    id INT PRIMARY KEY,
    parent_id INT,
    CONSTRAINT fk_self_ref FOREIGN KEY (parent_id) REFERENCES test_self_ref_part (id)
) PARTITION BY RANGE (id);

CREATE TABLE test_self_ref_part_p1 PARTITION OF test_self_ref_part FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_ref_part_p2 PARTITION OF test_self_ref_part FOR VALUES FROM (100) TO (200);

-- Execution: Inserting data triggers constraint checks and relies on the correct FK structure
INSERT INTO test_self_ref_part VALUES (1, NULL);
INSERT INTO test_self_ref_part VALUES (2, 1);

-- Teardown
DROP TABLE IF EXISTS test_self_ref_part CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_pk_part CASCADE;
CREATE TABLE test_pk_part (
    id INT,
    data TEXT,
    PRIMARY KEY (id)
) PARTITION BY LIST (id);

CREATE TABLE test_pk_part_p1 PARTITION OF test_pk_part FOR VALUES IN (1, 2);
CREATE TABLE test_pk_part_p2 PARTITION OF test_pk_part FOR VALUES IN (3, 4);

-- Execution: Operations that rely on PK constraint resolution
INSERT INTO test_pk_part VALUES (1, 'one');
INSERT INTO test_pk_part VALUES (2, 'two');
SELECT * FROM test_pk_part WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_pk_part CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_unique_part CASCADE;
CREATE TABLE test_unique_part (
    id INT,
    code TEXT UNIQUE
) PARTITION BY RANGE (id);

CREATE TABLE test_unique_part_p1 PARTITION OF test_unique_part FOR VALUES FROM (1) TO (100);
CREATE TABLE test_unique_part_p2 PARTITION OF test_unique_part FOR VALUES FROM (100) TO (200);

-- Execution: Operations relying on unique constraint index resolution
INSERT INTO test_unique_part VALUES (1, 'A');
INSERT INTO test_unique_part VALUES (2, 'B');
SELECT * FROM test_unique_part WHERE code = 'A';

-- Teardown
DROP TABLE IF EXISTS test_unique_part CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_excl_part CASCADE;
CREATE TABLE test_excl_part (
    id INT,
    ts tstzrange
) PARTITION BY RANGE (id);

CREATE TABLE test_excl_part_p1 PARTITION OF test_excl_part FOR VALUES FROM (1) TO (100);
CREATE TABLE test_excl_part_p2 PARTITION OF test_excl_part FOR VALUES FROM (100) TO (200);

-- Add exclusion constraint (requires btree_gist extension for range types usually, but simple range exclusion works)
ALTER TABLE test_excl_part ADD EXCLUDE USING gist (ts WITH &&);

-- Execution: Operations relying on exclusion constraint index resolution
INSERT INTO test_excl_part VALUES (1, '[2023-01-01, 2023-01-02)');
INSERT INTO test_excl_part VALUES (2, '[2023-01-02, 2023-01-03)');

-- Teardown
DROP TABLE IF EXISTS test_excl_part CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_check_part CASCADE;
CREATE TABLE test_check_part (
    id INT PRIMARY KEY,
    val INT CHECK (val > 0)
) PARTITION BY RANGE (id);

CREATE TABLE test_check_part_p1 PARTITION OF test_check_part FOR VALUES FROM (1) TO (100);
CREATE TABLE test_check_part_p2 PARTITION OF test_check_part FOR VALUES FROM (100) TO (200);

-- Execution: Operations that might scan constraints, ensuring check constraints don't interfere with index-constraint mapping
INSERT INTO test_check_part VALUES (1, 10);
INSERT INTO test_check_part VALUES (2, 20);
SELECT * FROM test_check_part WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_check_part CASCADE;

-- --- Test Case 6 ---
DROP TABLE IF EXISTS p1_121_parent CASCADE;
DROP TABLE IF EXISTS p1_121_child CASCADE;
CREATE TABLE p1_121_parent (
  id int,
  payload int,
  CONSTRAINT aaa_p1_121_parent_check CHECK (id >= 0),
  CONSTRAINT zzz_p1_121_parent_pk PRIMARY KEY (id)
) PARTITION BY RANGE (id);
CREATE TABLE p1_121_child (
  id int,
  payload int,
  CONSTRAINT aaa_p1_121_child_check CHECK (id >= 0),
  CONSTRAINT zzz_p1_121_child_pk PRIMARY KEY (id)
);
ALTER TABLE p1_121_parent ATTACH PARTITION p1_121_child FOR VALUES FROM (0) TO (100);
ALTER TABLE p1_121_parent DETACH PARTITION p1_121_child;
ALTER TABLE p1_121_parent ATTACH PARTITION p1_121_child FOR VALUES FROM (0) TO (100);
DROP TABLE IF EXISTS p1_121_parent CASCADE;
DROP TABLE IF EXISTS p1_121_child CASCADE;

-- --- Test Case 7 ---
DROP TABLE IF EXISTS p1_121_self_parent CASCADE;
DROP TABLE IF EXISTS p1_121_self_child CASCADE;
CREATE TABLE p1_121_self_parent (
  id int,
  parent_id int,
  CONSTRAINT zzz_p1_121_self_pk PRIMARY KEY (id),
  CONSTRAINT aaa_p1_121_self_fk FOREIGN KEY (parent_id) REFERENCES p1_121_self_parent(id)
) PARTITION BY RANGE (id);
CREATE TABLE p1_121_self_child (
  id int,
  parent_id int,
  CONSTRAINT zzz_p1_121_self_child_pk PRIMARY KEY (id),
  CONSTRAINT aaa_p1_121_self_child_fk FOREIGN KEY (parent_id) REFERENCES p1_121_self_parent(id)
);
ALTER TABLE p1_121_self_parent ATTACH PARTITION p1_121_self_child FOR VALUES FROM (0) TO (100);
INSERT INTO p1_121_self_parent VALUES (1, NULL), (2, 1);
ALTER TABLE p1_121_self_parent DETACH PARTITION p1_121_self_child;
ALTER TABLE p1_121_self_parent ATTACH PARTITION p1_121_self_child FOR VALUES FROM (0) TO (100);
DROP TABLE IF EXISTS p1_121_self_parent CASCADE;
DROP TABLE IF EXISTS p1_121_self_child CASCADE;

-- --- Test Case 8 ---
SET work_mem = '64kB';
SET enable_mergejoin = off;
SET enable_nestloop = off;
SET join_collapse_limit = 1;
SET from_collapse_limit = 1;

DROP TABLE IF EXISTS ma_129_probe_small CASCADE;
DROP TABLE IF EXISTS ma_129_probe_wide CASCADE;

CREATE TABLE ma_129_probe_small (id int);
INSERT INTO ma_129_probe_small SELECT generate_series(1, 2000);

CREATE TABLE ma_129_probe_wide AS
SELECT 1::int AS id, repeat('x', 1)::char(100000) AS payload
WHERE false;
INSERT INTO ma_129_probe_wide VALUES (1, repeat('w', 100000)::char(100000));
ANALYZE ma_129_probe_small;

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT length(w.payload)
FROM ma_129_probe_small s
JOIN ma_129_probe_wide w ON s.id = w.id;

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT length(w.payload)
FROM ma_129_probe_wide w
JOIN ma_129_probe_small s ON s.id = w.id;

RESET from_collapse_limit;
RESET join_collapse_limit;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

DROP TABLE IF EXISTS ma_129_probe_small CASCADE;
DROP TABLE IF EXISTS ma_129_probe_wide CASCADE;

-- --- Test Case 9 ---
SET client_min_messages = debug1;
SET log_min_messages = debug1;
SET debug_print_parse = on;
SET debug_pretty_print = off;

DROP TABLE IF EXISTS ma_130_probe_base CASCADE;
CREATE TABLE ma_130_probe_base (
  id int,
  val int,
  CONSTRAINT ma_130_probe_inline_check CHECK (id > 0)
);

ALTER TABLE ma_130_probe_base
  ADD CONSTRAINT ma_130_probe_not_valid CHECK (val > 0) NOT VALID;

ALTER TABLE ma_130_probe_base
  ADD CONSTRAINT ma_130_probe_valid CHECK (id + val > 0);

SET debug_print_parse = off;
RESET debug_pretty_print;
RESET log_min_messages;
RESET client_min_messages;

DROP TABLE IF EXISTS ma_130_probe_base CASCADE;

-- --- Test Case 10 ---
DROP TABLE IF EXISTS ma_127_child CASCADE;
DROP TABLE IF EXISTS ma_127_parent CASCADE;
DROP TABLE IF EXISTS ma_127_ref CASCADE;

CREATE TABLE ma_127_ref (
  id int PRIMARY KEY
);

CREATE TABLE ma_127_parent (
  id int PRIMARY KEY,
  ref_id int
) PARTITION BY RANGE (id);

ALTER TABLE ma_127_parent
  ADD CONSTRAINT ma_127_parent_ref_fk
  FOREIGN KEY (ref_id) REFERENCES ma_127_ref(id);

CREATE TABLE ma_127_child (
  id int PRIMARY KEY,
  ref_id int
);

ALTER TABLE ma_127_child
  ADD CONSTRAINT ma_127_parent_ref_fk CHECK (id > 0);

ALTER TABLE ma_127_parent
  ATTACH PARTITION ma_127_child FOR VALUES FROM (1) TO (100);

SELECT conname, contype
FROM pg_constraint
WHERE conrelid = 'ma_127_child'::regclass
ORDER BY conname, contype;

DROP TABLE IF EXISTS ma_127_parent CASCADE;
DROP TABLE IF EXISTS ma_127_child CASCADE;
DROP TABLE IF EXISTS ma_127_ref CASCADE;

