-- ===== Commit 109 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 SELECT generate_series(1, 100), generate_series(1, 100);
INSERT INTO test_t2 SELECT generate_series(1, 100), generate_series(1, 100);

-- Execution
-- This query structure often leads to MemoizePath for the inner subquery
-- which then needs to be reparameterized if used in a join context.
EXPLAIN (COSTS OFF)
SELECT t1.id, t1.val
FROM test_t1 t1
WHERE EXISTS (
    SELECT 1 FROM test_t2 t2 WHERE t2.id = t1.id
);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 VALUES (1, 10), (NULL, 20), (3, 30);
INSERT INTO test_t2 VALUES (1, 100), (2, 200), (NULL, 300);

-- Execution
EXPLAIN (COSTS OFF)
SELECT t1.id, t1.val
FROM test_t1 t1
WHERE EXISTS (
    SELECT 1 FROM test_t2 t2 WHERE t2.id = t1.id
);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
-- Insert no data

-- Execution
EXPLAIN (COSTS OFF)
SELECT t1.id, t1.val
FROM test_t1 t1
WHERE EXISTS (
    SELECT 1 FROM test_t2 t2 WHERE t2.id = t1.id
);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 SELECT 1, generate_series(1, 100); -- Many duplicates of id=1
INSERT INTO test_t2 SELECT 1, generate_series(1, 100);

-- Execution
EXPLAIN (COSTS OFF)
SELECT t1.id, t1.val
FROM test_t1 t1
WHERE EXISTS (
    SELECT 1 FROM test_t2 t2 WHERE t2.id = t1.id
);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
CREATE TABLE test_t3 (id INT, val INT);
INSERT INTO test_t1 SELECT generate_series(1, 50), generate_series(1, 50);
INSERT INTO test_t2 SELECT generate_series(1, 50), generate_series(1, 50);
INSERT INTO test_t3 SELECT generate_series(1, 50), generate_series(1, 50);

-- Execution
-- This complex join might trigger MemoizePath for one of the subqueries
-- and require reparameterization as it's joined with other tables.
EXPLAIN (COSTS OFF)
SELECT t1.id, t2.val, t3.val
FROM test_t1 t1
JOIN test_t2 t2 ON t2.id = t1.id
WHERE EXISTS (
    SELECT 1 FROM test_t3 t3 WHERE t3.id = t1.id
);

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS suite_optimizer_outer1 CASCADE;
DROP TABLE IF EXISTS suite_optimizer_outer2 CASCADE;
DROP TABLE IF EXISTS suite_optimizer_inner CASCADE;
CREATE TABLE suite_optimizer_outer1 (a int, b int);
CREATE TABLE suite_optimizer_outer2 (x int, y int);
CREATE TABLE suite_optimizer_inner (id int, val int);
INSERT INTO suite_optimizer_outer1 SELECT i, i*2 FROM generate_series(1,100) i;
INSERT INTO suite_optimizer_outer2 SELECT i, i*3 FROM generate_series(1,100) i;
INSERT INTO suite_optimizer_inner SELECT i, i*4 FROM generate_series(1,200) i;
CREATE INDEX ON suite_optimizer_inner (val);
CREATE INDEX ON suite_optimizer_inner (id);
ANALYZE suite_optimizer_outer1, suite_optimizer_outer2, suite_optimizer_inner;

-- Execution
SET enable_hashjoin = off;
SET enable_mergejoin = off;
EXPLAIN (costs off)
SELECT *
FROM suite_optimizer_outer1 o1
JOIN suite_optimizer_outer2 o2 ON o1.a = o2.x
JOIN LATERAL (
    SELECT * FROM suite_optimizer_inner
    WHERE val = o1.b AND id = o2.y
) sub ON true;

-- Teardown
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS suite_optimizer_outer1 CASCADE;
DROP TABLE IF EXISTS suite_optimizer_outer2 CASCADE;
DROP TABLE IF EXISTS suite_optimizer_inner CASCADE;

-- --- Test Case 7 ---
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_nestloop = on;
DROP TABLE IF EXISTS ma_109_outer1 CASCADE;
DROP TABLE IF EXISTS ma_109_outer2 CASCADE;
DROP TABLE IF EXISTS ma_109_inner CASCADE;
CREATE TABLE ma_109_outer1 (a int, b int);
CREATE TABLE ma_109_outer2 (a int, b int);
CREATE TABLE ma_109_inner (a int, b int, payload text);
INSERT INTO ma_109_outer1 SELECT i % 20, i FROM generate_series(1, 400) AS g(i);
INSERT INTO ma_109_outer2 SELECT i % 20, i FROM generate_series(1, 400) AS g(i);
INSERT INTO ma_109_inner SELECT i % 20, i % 50, repeat('x', 16) FROM generate_series(1, 2000) AS g(i);
CREATE INDEX ma_109_inner_ab_idx ON ma_109_inner (a, b);
ANALYZE ma_109_outer1;
ANALYZE ma_109_outer2;
ANALYZE ma_109_inner;
EXPLAIN (COSTS OFF)
SELECT count(*)
FROM ma_109_outer1 o1
JOIN ma_109_outer2 o2 ON o2.a = o1.a
WHERE EXISTS (
  SELECT 1
  FROM ma_109_inner i
  WHERE i.a = o1.a
    AND i.b = o2.b
);
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_nestloop;
DROP TABLE IF EXISTS ma_109_outer1 CASCADE;
DROP TABLE IF EXISTS ma_109_outer2 CASCADE;
DROP TABLE IF EXISTS ma_109_inner CASCADE;

-- --- Test Case 8 ---
SET geqo = off;
SET enable_partitionwise_join = on;
SET enable_partitionwise_aggregate = on;
SET constraint_exclusion = on;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_nestloop = on;
SET enable_material = off;
DROP TABLE IF EXISTS ma_109_outer_v11 CASCADE;
DROP TABLE IF EXISTS ma_109_inner_v11 CASCADE;
CREATE TABLE ma_109_outer_v11(k int, x int, lim int) PARTITION BY RANGE (k);
CREATE TABLE ma_109_outer_v11_low PARTITION OF ma_109_outer_v11 FOR VALUES FROM (0) TO (50);
CREATE TABLE ma_109_outer_v11_high PARTITION OF ma_109_outer_v11 FOR VALUES FROM (50) TO (100);
CREATE TABLE ma_109_inner_v11(k int, x int, v int, payload text) PARTITION BY RANGE (k);
CREATE TABLE ma_109_inner_v11_low PARTITION OF ma_109_inner_v11
  FOR VALUES FROM (0) TO (50) PARTITION BY RANGE (v);
CREATE TABLE ma_109_inner_v11_low_a PARTITION OF ma_109_inner_v11_low
  FOR VALUES FROM (0) TO (2500);
CREATE TABLE ma_109_inner_v11_low_b PARTITION OF ma_109_inner_v11_low
  FOR VALUES FROM (2500) TO (6000);
CREATE TABLE ma_109_inner_v11_high PARTITION OF ma_109_inner_v11 FOR VALUES FROM (50) TO (100);
INSERT INTO ma_109_outer_v11 SELECT i % 100, i % 200, i FROM generate_series(1, 1200) AS g(i);
INSERT INTO ma_109_inner_v11
SELECT i % 100, i % 200, i, repeat(chr(121), 20)
FROM generate_series(1, 5000) AS g(i);
CREATE INDEX ma_109_inner_v11_low_a_idx ON ma_109_inner_v11_low_a(v);
CREATE INDEX ma_109_inner_v11_low_b_idx ON ma_109_inner_v11_low_b(v);
CREATE INDEX ma_109_inner_v11_high_idx ON ma_109_inner_v11_high(k, x, v);
ANALYZE ma_109_outer_v11;
ANALYZE ma_109_inner_v11;
EXPLAIN (COSTS OFF)
SELECT count(*)
FROM ma_109_outer_v11 o
JOIN ma_109_inner_v11 i
  ON i.k = o.k
 AND ((i.k < 50 AND i.v >= 0)
      OR (i.k >= 50 AND i.x = o.x AND i.v >= o.lim));
RESET enable_material;
RESET enable_nestloop;
RESET enable_mergejoin;
RESET enable_hashjoin;
RESET constraint_exclusion;
RESET enable_partitionwise_aggregate;
RESET enable_partitionwise_join;
RESET geqo;
DROP TABLE IF EXISTS ma_109_outer_v11 CASCADE;
DROP TABLE IF EXISTS ma_109_inner_v11 CASCADE;

