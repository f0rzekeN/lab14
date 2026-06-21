-- ===== Commit 109 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS v21_109_dim CASCADE;
DROP TABLE IF EXISTS v21_109_fact CASCADE;
DROP TABLE IF EXISTS v21_109_fact_low CASCADE;
DROP TABLE IF EXISTS v21_109_fact_high CASCADE;
DROP TABLE IF EXISTS v21_109_fact_low_a CASCADE;
DROP TABLE IF EXISTS v21_109_fact_low_b CASCADE;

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

SELECT count(*)
FROM v21_109_dim AS d
JOIN v21_109_fact AS f ON f.dim_id = d.id
WHERE d.id < 10;
RESET enable_hashjoin;
RESET enable_mergejoin;

DROP TABLE IF EXISTS v21_109_dim CASCADE;
DROP TABLE IF EXISTS v21_109_fact CASCADE;

