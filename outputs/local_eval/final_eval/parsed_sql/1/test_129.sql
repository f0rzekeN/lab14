-- ===== Commit 129 =====
-- Source:  - 

-- --- Test Case 1 ---
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_wide CASCADE;
CREATE TABLE test_wide (id INT, data text);
INSERT INTO test_wide SELECT generate_series(1, 100), repeat('x', 10000);
ANALYZE test_wide;
SELECT * FROM test_wide WHERE id = 1;
DROP TABLE IF EXISTS test_wide CASCADE;
RESET work_mem;

-- --- Test Case 2 ---
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_manycols CASCADE;
CREATE TABLE test_manycols (a int, b int, c int, d int, e int, f int, g int, h int, i int, j int, k int, l int, m int, n int, o int, p int, q int, r int, s int, t int);
INSERT INTO test_manycols SELECT 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20 FROM generate_series(1, 50);
ANALYZE test_manycols;
SELECT * FROM test_manycols WHERE a = 1;
DROP TABLE IF EXISTS test_manycols CASCADE;
RESET work_mem;

-- --- Test Case 3 ---
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_null CASCADE;
CREATE TABLE test_null (id INT, val text);
INSERT INTO test_null VALUES (1, repeat('y', 5000)), (NULL, repeat('z', 5000)), (2, repeat('w', 5000));
ANALYZE test_null;
SELECT * FROM test_null t1 JOIN test_null t2 ON t1.id = t2.id;
DROP TABLE IF EXISTS test_null CASCADE;
RESET work_mem;

-- --- Test Case 4 ---
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_dup CASCADE;
CREATE TABLE test_dup (id INT, val text);
INSERT INTO test_dup SELECT 1, repeat('a', 5000) FROM generate_series(1, 10);
INSERT INTO test_dup SELECT 2, repeat('b', 5000) FROM generate_series(1, 10);
ANALYZE test_dup;
SELECT * FROM test_dup t1 JOIN test_dup t2 ON t1.id = t2.id;
DROP TABLE IF EXISTS test_dup CASCADE;
RESET work_mem;

-- --- Test Case 5 ---
SET work_mem = '64kB';
DROP TABLE IF EXISTS test_empty CASCADE;
CREATE TABLE test_empty (id INT, val text);
ANALYZE test_empty;
SELECT * FROM test_empty t1 JOIN test_empty t2 ON t1.id = t2.id;
DROP TABLE IF EXISTS test_empty CASCADE;
RESET work_mem;

-- --- Test Case 6 ---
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

-- --- Test Case 7 ---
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

