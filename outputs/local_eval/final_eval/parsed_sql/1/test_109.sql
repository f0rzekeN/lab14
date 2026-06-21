-- ===== Commit 109 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Partitioned tables with parameterized paths
DROP TABLE IF EXISTS part_parent CASCADE;
DROP TABLE IF EXISTS part_child CASCADE;
CREATE TABLE part_parent (id INT PRIMARY KEY) PARTITION BY RANGE (id);
CREATE TABLE part_parent_1 PARTITION OF part_parent FOR VALUES FROM (1) TO (100);
CREATE TABLE part_parent_2 PARTITION OF part_parent FOR VALUES FROM (100) TO (200);
INSERT INTO part_parent SELECT generate_series(1, 199);

CREATE TABLE part_child (pid INT, val INT);
INSERT INTO part_child SELECT i, i*10 FROM generate_series(1, 199) i;
CREATE INDEX idx_child_pid ON part_child (pid);
ANALYZE part_parent;
ANALYZE part_child;

-- Execution: Parameterized nested loop triggers Memoize + reparameterize_path
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SELECT * FROM part_parent p JOIN part_child c ON p.id = c.pid WHERE p.id < 50;
RESET enable_hashjoin;
RESET enable_mergejoin;

-- Teardown
DROP TABLE IF EXISTS part_child CASCADE;
DROP TABLE IF EXISTS part_parent CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS driver_tbl CASCADE;
DROP TABLE IF EXISTS part_tbl CASCADE;
CREATE TABLE driver_tbl (id INT PRIMARY KEY, val INT);
INSERT INTO driver_tbl SELECT generate_series(1, 30), generate_series(1, 30);
CREATE TABLE part_tbl (id INT, ref_id INT) PARTITION BY RANGE (id);
CREATE TABLE part_p1 PARTITION OF part_tbl FOR VALUES FROM (1) TO (50);
CREATE TABLE part_p2 PARTITION OF part_tbl FOR VALUES FROM (50) TO (100);
INSERT INTO part_tbl SELECT generate_series(1, 99), (generate_series(1, 99) % 30) + 1;
CREATE INDEX idx_part_ref ON part_tbl(ref_id);
ANALYZE part_tbl;
ANALYZE driver_tbl;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SELECT * FROM driver_tbl JOIN part_tbl ON driver_tbl.id = part_tbl.ref_id WHERE driver_tbl.val > 5;
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS part_tbl CASCADE;
DROP TABLE IF EXISTS driver_tbl CASCADE;

-- --- Test Case 3 ---
DROP TABLE IF EXISTS v21_109_fact CASCADE;
DROP TABLE IF EXISTS v21_109_dim CASCADE;
CREATE TABLE v21_109_dim (id integer PRIMARY KEY, payload text);
INSERT INTO v21_109_dim SELECT i, 'd' || i FROM generate_series(1, 20) AS g(i);
CREATE TABLE v21_109_fact (part integer, subpart integer, dim_id integer, payload text) PARTITION BY RANGE (part);
CREATE TABLE v21_109_fact_low PARTITION OF v21_109_fact FOR VALUES FROM (0) TO (50) PARTITION BY RANGE (subpart);
CREATE TABLE v21_109_fact_low_a PARTITION OF v21_109_fact_low FOR VALUES FROM (0) TO (50);
CREATE TABLE v21_109_fact_low_b PARTITION OF v21_109_fact_low FOR VALUES FROM (50) TO (100);
CREATE TABLE v21_109_fact_high PARTITION OF v21_109_fact FOR VALUES FROM (50) TO (100);
INSERT INTO v21_109_fact SELECT i % 100, i % 100, i % 20 + 1, 'f' || i FROM generate_series(1, 2000) AS g(i);
CREATE INDEX ON v21_109_fact_high (dim_id);
ANALYZE v21_109_dim;
ANALYZE v21_109_fact;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
EXPLAIN (COSTS OFF)
SELECT *
FROM v21_109_dim AS d
JOIN v21_109_fact AS f ON f.dim_id = d.id
WHERE d.id < 10;
RESET enable_hashjoin;
RESET enable_mergejoin;
DROP TABLE IF EXISTS v21_109_fact CASCADE;
DROP TABLE IF EXISTS v21_109_dim CASCADE;

