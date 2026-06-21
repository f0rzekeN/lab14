-- ===== Commit 113 =====
-- Source:  - 

-- --- Test Case 1 ---
SELECT 1;

-- --- Test Case 2 ---
SET enable_seqscan = off;
DROP TABLE IF EXISTS ma_113_endpoint CASCADE;
CREATE TABLE ma_113_endpoint (id int PRIMARY KEY, filler text) WITH (fillfactor = 10);
INSERT INTO ma_113_endpoint
SELECT i, repeat('x', 7000)
FROM generate_series(1, 180) AS g(i);
ANALYZE ma_113_endpoint;
DELETE FROM ma_113_endpoint WHERE id <= 140;
EXPLAIN (COSTS OFF)
SELECT * FROM ma_113_endpoint WHERE id < 160;
EXPLAIN (COSTS OFF)
SELECT * FROM ma_113_endpoint WHERE id > 20;
RESET enable_seqscan;
DROP TABLE IF EXISTS ma_113_endpoint CASCADE;

-- --- Test Case 3 ---
SET enable_seqscan = off;
DROP TABLE IF EXISTS ma_113_endpoint_v3 CASCADE;
CREATE TABLE ma_113_endpoint_v3 (id int PRIMARY KEY, filler text)
  WITH (fillfactor = 10, autovacuum_enabled = false);
INSERT INTO ma_113_endpoint_v3
SELECT i, repeat('v', 7000)
FROM generate_series(1000, 1250) AS g(i);
ANALYZE ma_113_endpoint_v3;
INSERT INTO ma_113_endpoint_v3
SELECT -i, repeat('l', 7000)
FROM generate_series(1, 180) AS g(i);
INSERT INTO ma_113_endpoint_v3
SELECT 2000 + i, repeat('h', 7000)
FROM generate_series(1, 180) AS g(i);
DELETE FROM ma_113_endpoint_v3 WHERE id < 0 OR id > 2000;
EXPLAIN (COSTS OFF)
SELECT * FROM ma_113_endpoint_v3 WHERE id < 900;
EXPLAIN (COSTS OFF)
SELECT * FROM ma_113_endpoint_v3 WHERE id > 1300;
RESET enable_seqscan;
DROP TABLE IF EXISTS ma_113_endpoint_v3 CASCADE;

-- --- Test Case 4 ---
SET enable_seqscan = off;
DROP TABLE IF EXISTS ma_113_endpoint_v5 CASCADE;
CREATE TABLE ma_113_endpoint_v5 (id int PRIMARY KEY, filler text)
  WITH (fillfactor = 10, autovacuum_enabled = false);
INSERT INTO ma_113_endpoint_v5
SELECT i, repeat('v', 7000)
FROM generate_series(100000, 100250) AS g(i);
ANALYZE ma_113_endpoint_v5;
INSERT INTO ma_113_endpoint_v5
SELECT -i, repeat('l', 7000)
FROM generate_series(1, 2600) AS g(i);
INSERT INTO ma_113_endpoint_v5
SELECT 200000 + i, repeat('h', 7000)
FROM generate_series(1, 2600) AS g(i);
DELETE FROM ma_113_endpoint_v5 WHERE id < 0 OR id > 200000;
EXPLAIN (COSTS OFF)
SELECT * FROM ma_113_endpoint_v5 WHERE id < 90000;
EXPLAIN (COSTS OFF)
SELECT * FROM ma_113_endpoint_v5 WHERE id > 110000;
RESET enable_seqscan;
DROP TABLE IF EXISTS ma_113_endpoint_v5 CASCADE;

