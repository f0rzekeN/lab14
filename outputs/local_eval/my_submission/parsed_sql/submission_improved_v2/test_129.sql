-- ===== Commit 129 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===: Disable other join types, minimal work_mem
SET enable_nestloop = off;
SET enable_mergejoin = off;
SET work_mem = '64kB';
CREATE TABLE test_tiny_hash (id INT, val TEXT);
INSERT INTO test_tiny_hash VALUES (1, 'x');
ANALYZE test_tiny_hash;
-- === Main Test ===: Self hash join on 1-row table with 64kB work_mem
-- The inner relation is so small that hash_table_bytes may be <= bucket_size
SELECT count(*) FROM test_tiny_hash t1 JOIN test_tiny_hash t2 ON t1.id = t2.id;
-- === Cleanup ===
RESET enable_nestloop;
RESET enable_mergejoin;
RESET work_mem;

-- --- Test Case 2 ---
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

