-- ===== Commit 129 =====
-- Source:  - 

-- --- Test Case 1 ---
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

-- --- Test Case 2 ---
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

-- --- Test Case 3 ---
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

-- --- Test Case 4 ---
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

