-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;
CREATE TABLE t1 (a int);
CREATE TABLE t2 (a int);
INSERT INTO t1 VALUES (1), (2);
INSERT INTO t2 VALUES (3), (4);

-- Execution: UNION ALL query that triggers pulling up leaf subqueries
SELECT * FROM (SELECT a FROM t1 UNION ALL SELECT a FROM t2) AS u;

-- Teardown
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;
CREATE TABLE t1 (a int);
CREATE TABLE t2 (a int);
INSERT INTO t1 VALUES (1);
INSERT INTO t2 VALUES (2);

-- Execution: UNION ALL without any PlaceHolderVars
SELECT * FROM (SELECT a FROM t1 UNION ALL SELECT a FROM t2) AS u;

-- Teardown
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS t2 CASCADE;

-- --- Test Case 3 ---
-- prepjointree substitute_phv_relids on appinfo->translated_vars (3542):
-- pull up a UNION ALL subquery sitting on the nullable side of a LEFT JOIN
CREATE TABLE t108a(a int, x int); CREATE TABLE t108b(a int, x int); CREATE TABLE t108c(a int);
INSERT INTO t108a VALUES (1,10),(2,11); INSERT INTO t108b VALUES (1,20),(3,21); INSERT INTO t108c VALUES (1),(2),(3);
SELECT * FROM t108c c LEFT JOIN (SELECT a, x FROM t108a UNION ALL SELECT a, x FROM t108b) u ON c.a = u.a;
SELECT * FROM (SELECT a FROM t108a UNION ALL SELECT a FROM t108b) u, t108c c WHERE c.a = u.a;
DROP TABLE t108a, t108b, t108c;

