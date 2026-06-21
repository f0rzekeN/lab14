-- ===== Commit 129 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_hash_small_mem CASCADE;
CREATE TABLE test_hash_small_mem (
    id INT,
    padding TEXT
);
-- Insert a row with a large payload to increase tupsize
INSERT INTO test_hash_small_mem VALUES (1, repeat('x', 10000));

-- Execution
-- Set work_mem very low to force hash_table_bytes to be small relative to bucket_size
SET work_mem = '1kB';
SELECT id FROM test_hash_small_mem WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_hash_small_mem CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_hash_normal_mem CASCADE;
CREATE TABLE test_hash_normal_mem (
    id INT,
    val TEXT
);
INSERT INTO test_hash_normal_mem SELECT generate_series(1, 1000), 'small';

-- Execution
-- Use default or large work_mem to ensure hash_table_bytes is significantly larger than bucket_size
SET work_mem = '64MB';
SELECT id FROM test_hash_normal_mem WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_hash_normal_mem CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_hash_nulls CASCADE;
CREATE TABLE test_hash_nulls (
    id INT,
    data TEXT
);
INSERT INTO test_hash_nulls VALUES (1, NULL), (2, repeat('y', 5000));

-- Execution
SET work_mem = '1kB';
SELECT id FROM test_hash_nulls WHERE data IS NULL;

-- Teardown
DROP TABLE IF EXISTS test_hash_nulls CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_hash_empty CASCADE;
CREATE TABLE test_hash_empty (
    id INT,
    data TEXT
);

-- Execution
SET work_mem = '1kB';
SELECT id FROM test_hash_empty WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_hash_empty CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_hash_dupes CASCADE;
CREATE TABLE test_hash_dupes (
    id INT,
    data TEXT
);
INSERT INTO test_hash_dupes VALUES (1, repeat('z', 8000)), (1, repeat('z', 8000));

-- Execution
SET work_mem = '1kB';
SELECT id FROM test_hash_dupes WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_hash_dupes CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS suite_executor_t1 CASCADE;
DROP TABLE IF EXISTS suite_executor_t2 CASCADE;
CREATE TABLE suite_executor_t1 (id INT, wide TEXT);
CREATE TABLE suite_executor_t2 (id INT, val INT);
-- Insert wide rows to ensure large tuple width
INSERT INTO suite_executor_t1 SELECT g, repeat('x', 3000) FROM generate_series(1, 100) g;
INSERT INTO suite_executor_t2 SELECT g, g FROM generate_series(1, 100) g;
SET work_mem = '64kB';
SET enable_mergejoin = off;
SET enable_nestloop = off;

-- Execution: Hash join with narrow work_mem, aggregate using empty grouping set
SELECT t1.id, sum(t2.val)
FROM suite_executor_t1 t1 JOIN suite_executor_t2 t2 ON t1.id = t2.id
GROUP BY GROUPING SETS ((), t1.id);

-- Teardown
RESET work_mem;
RESET enable_mergejoin;
RESET enable_nestloop;
DROP TABLE IF EXISTS suite_executor_t1 CASCADE;
DROP TABLE IF EXISTS suite_executor_t2 CASCADE;

-- --- Test Case 7 ---
-- Setup
DROP TABLE IF EXISTS suite_executor_idx CASCADE;
DROP TABLE IF EXISTS suite_executor_mj CASCADE;
CREATE TABLE suite_executor_idx (a INT, b INT, c TEXT);
CREATE TABLE suite_executor_mj (a INT);
-- Enough data to make index scan attractive and reorder queue non‑trivial
INSERT INTO suite_executor_idx SELECT g, g%10, 'data' FROM generate_series(1, 1000) g;
INSERT INTO suite_executor_mj SELECT g FROM generate_series(1, 100) g;
-- Index order (b,a) differs from the join key (a), forcing reorder queue usage
CREATE INDEX suite_executor_idx_ba_idx ON suite_executor_idx (b, a);
ANALYZE suite_executor_idx;
ANALYZE suite_executor_mj;
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_seqscan = off;

-- Execution inside a transaction so cursor survives between statements
BEGIN;
DECLARE suite_executor_cur CURSOR FOR
SELECT idx.a, mj.a
FROM suite_executor_idx idx JOIN suite_executor_mj mj ON idx.a = mj.a;
-- Fetch some rows to populate the reorder queue partially
FETCH 10 FROM suite_executor_cur;
-- Close and re‑open to trigger ExecReScanIndexScan (which must free queued tuples)
CLOSE suite_executor_cur;
DECLARE suite_executor_cur CURSOR FOR
SELECT idx.a, mj.a
FROM suite_executor_idx idx JOIN suite_executor_mj mj ON idx.a = mj.a;
FETCH 10 FROM suite_executor_cur;
CLOSE suite_executor_cur;
COMMIT;

-- Teardown
RESET enable_hashjoin;
RESET enable_nestloop;
RESET enable_seqscan;
DROP TABLE IF EXISTS suite_executor_idx CASCADE;
DROP TABLE IF EXISTS suite_executor_mj CASCADE;

-- --- Test Case 8 ---
SET work_mem = '64kB';
SET enable_mergejoin = off;
SET enable_nestloop = off;
DROP TABLE IF EXISTS ma_129_wide_outer CASCADE;
DROP TABLE IF EXISTS ma_129_wide_inner CASCADE;
CREATE TABLE ma_129_wide_outer (id int);
CREATE TABLE ma_129_wide_inner (id int, payload char(100000));
INSERT INTO ma_129_wide_outer VALUES (1), (2);
INSERT INTO ma_129_wide_inner VALUES (1, 'x'), (2, 'y');
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT *
FROM ma_129_wide_outer o
JOIN ma_129_wide_inner i USING (id);
RESET enable_mergejoin;
RESET enable_nestloop;
RESET work_mem;
DROP TABLE IF EXISTS ma_129_wide_outer CASCADE;
DROP TABLE IF EXISTS ma_129_wide_inner CASCADE;

