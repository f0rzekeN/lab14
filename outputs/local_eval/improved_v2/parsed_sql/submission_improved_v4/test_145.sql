-- ===== Commit 145 =====
-- Source:  - 

-- --- Test Case 1 ---
SELECT 1;

-- --- Test Case 2 ---
SET enable_seqscan = off;
SET enable_bitmapscan = off;
SET enable_indexonlyscan = off;
DROP TABLE IF EXISTS ma_145_outer_v4 CASCADE;
DROP TABLE IF EXISTS ma_145_circles_v4 CASCADE;
CREATE TABLE ma_145_outer_v4 (id int, q point);
CREATE TABLE ma_145_circles_v4 (id int, c circle);
INSERT INTO ma_145_outer_v4 VALUES
  (1, point '(0,0)'),
  (2, point '(200,200)'),
  (3, point '(400,400)'),
  (4, point '(600,600)');
INSERT INTO ma_145_circles_v4
SELECT i, circle(point((i * 37) % 900, (i * 53) % 900), 20 + (i % 17))
FROM generate_series(1, 4000) AS g(i);
CREATE INDEX ma_145_circles_v4_gist ON ma_145_circles_v4 USING gist (c);
ANALYZE ma_145_outer_v4;
ANALYZE ma_145_circles_v4;
EXPLAIN (COSTS OFF)
SELECT o.id, s.id
FROM ma_145_outer_v4 o
CROSS JOIN LATERAL (
  SELECT c.id
  FROM ma_145_circles_v4 c
  ORDER BY c.c <-> o.q
  LIMIT 12
) s;
SELECT o.id, s.id
FROM ma_145_outer_v4 o
CROSS JOIN LATERAL (
  SELECT c.id
  FROM ma_145_circles_v4 c
  ORDER BY c.c <-> o.q
  LIMIT 12
) s;
RESET enable_indexonlyscan;
RESET enable_bitmapscan;
RESET enable_seqscan;
DROP TABLE IF EXISTS ma_145_outer_v4 CASCADE;
DROP TABLE IF EXISTS ma_145_circles_v4 CASCADE;

