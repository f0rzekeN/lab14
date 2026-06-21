-- ===== Commit 145 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Two tables with index, nested loop forces rescan of inner index scan
DROP TABLE IF EXISTS idx_outer CASCADE;
DROP TABLE IF EXISTS idx_inner CASCADE;
CREATE TABLE idx_outer (x INT);
INSERT INTO idx_outer VALUES (1), (2), (3);
CREATE TABLE idx_inner (a INT, b INT);
INSERT INTO idx_inner SELECT i, i*10 FROM generate_series(1,100) i;
CREATE INDEX idx_inner_ab ON idx_inner (a, b);
ANALYZE idx_outer;
ANALYZE idx_inner;

-- Execution: Nested loop with IndexScan ordered by b (reorder queue) on inner side
-- Force nested loop and disable other join methods
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_seqscan = off;
SELECT * FROM idx_outer o JOIN idx_inner i ON o.x = i.a ORDER BY i.b LIMIT 10;
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_seqscan;

-- Teardown
DROP TABLE IF EXISTS idx_outer CASCADE;
DROP TABLE IF EXISTS idx_inner CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS idx_outer CASCADE;
DROP TABLE IF EXISTS idx_inner CASCADE;
CREATE TABLE idx_outer (x INT);
INSERT INTO idx_outer SELECT generate_series(1, 30);
CREATE TABLE idx_inner (y INT, z INT);
INSERT INTO idx_inner SELECT i, i % 10 FROM generate_series(1, 500) i;
CREATE INDEX idx_inner_y ON idx_inner(y);
ANALYZE idx_outer;
ANALYZE idx_inner;
SET enable_hashjoin = off;
SET enable_mergejoin = off;
SET enable_seqscan = off;
SELECT * FROM idx_outer JOIN idx_inner ON idx_outer.x = idx_inner.y ORDER BY idx_inner.z;
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_seqscan;
DROP TABLE IF EXISTS idx_inner CASCADE;
DROP TABLE IF EXISTS idx_outer CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS idx_test CASCADE;
CREATE TABLE idx_test (id INT PRIMARY KEY, val INT, cat INT);
INSERT INTO idx_test SELECT i, i % 10, i % 5 FROM generate_series(1, 500) i;
CREATE INDEX idx_test_val ON idx_test(val);

-- Execution: correlated subquery forces index scan rescan
SELECT * FROM idx_test t1 WHERE EXISTS (SELECT 1 FROM idx_test t2 WHERE t2.id = t1.cat ORDER BY t2.val);

-- Also try LATERAL join with ORDER BY
DROP TABLE IF EXISTS outer_t CASCADE;
CREATE TABLE outer_t (x INT);
INSERT INTO outer_t SELECT generate_series(1, 20);
SELECT * FROM outer_t, LATERAL (SELECT * FROM idx_test WHERE idx_test.id = outer_t.x ORDER BY val LIMIT 3) sub;

-- Teardown
DROP TABLE IF EXISTS outer_t CASCADE;
DROP TABLE IF EXISTS idx_test CASCADE;

-- --- Test Case 4 ---
DROP TABLE IF EXISTS v21_145_polygon CASCADE;
CREATE TABLE v21_145_polygon (id integer, p polygon);
INSERT INTO v21_145_polygon
SELECT i, polygon(circle(point(i % 40, i / 40), 1 + (i % 7)))
FROM generate_series(1, 800) AS g(i);
CREATE INDEX v21_145_polygon_gist ON v21_145_polygon USING gist (p);
ANALYZE v21_145_polygon;
SET enable_seqscan = off;
SELECT q.x,
       (SELECT id
        FROM v21_145_polygon
        ORDER BY p <-> point(q.x, q.x)
        LIMIT 1)
FROM generate_series(1, 30) AS q(x);
RESET enable_seqscan;
DROP TABLE IF EXISTS v21_145_polygon CASCADE;

-- --- Test Case 5 ---
-- nodeIndexscan ExecReScanIndexScan reorder-queue flush (580-581): an INEXACT GiST KNN
-- (circle/polygon <-> point, recheck=true) as the regular Index Scan (select a non-indexed
-- column) inner of a nestloop, LIMIT leaves the reorder queue non-empty, rescan flushes it.
CREATE TABLE b145c(c circle, pad int);
INSERT INTO b145c SELECT circle(point(g,g),1), g FROM generate_series(1,300) g;
CREATE INDEX b145ci ON b145c USING gist(c);
ANALYZE b145c;
CREATE TABLE b145poly(p polygon, pad int);
INSERT INTO b145poly SELECT polygon(box(point(g,g),point(g+2,g+2))), g FROM generate_series(1,300) g;
CREATE INDEX b145pi ON b145poly USING gist(p);
ANALYZE b145poly;
CREATE TABLE b145o(x int, y int);
INSERT INTO b145o VALUES (1,1),(50,50),(150,150),(250,250),(10,10),(99,99);
ANALYZE b145o;
SET enable_seqscan=off; SET enable_material=off; SET enable_hashjoin=off; SET enable_mergejoin=off;
SELECT o.x, s.d, s.pad FROM b145o o,
  LATERAL (SELECT c <-> point(o.x,o.y) AS d, pad FROM b145c ORDER BY c <-> point(o.x,o.y) LIMIT 2) s;
SELECT o.x, s.d, s.pad FROM b145o o,
  LATERAL (SELECT p <-> point(o.x,o.y) AS d, pad FROM b145poly ORDER BY p <-> point(o.x,o.y) LIMIT 2) s;
RESET enable_seqscan; RESET enable_material; RESET enable_hashjoin; RESET enable_mergejoin;
DROP TABLE b145c, b145poly, b145o;

