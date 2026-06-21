-- ===== Commit 132 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Two tables for join
DROP TABLE IF EXISTS lock_t1 CASCADE;
DROP TABLE IF EXISTS lock_t2 CASCADE;
CREATE TABLE lock_t1 (a INT);
CREATE TABLE lock_t2 (b INT);
INSERT INTO lock_t1 VALUES (1), (2);
INSERT INTO lock_t2 VALUES (1), (3);

-- Execution: FOR UPDATE on comma-join triggers transformLockingClause skip for unnamed join RTE
SELECT * FROM lock_t1, lock_t2 WHERE lock_t1.a = lock_t2.b FOR UPDATE OF lock_t1;

-- Teardown
DROP TABLE IF EXISTS lock_t1 CASCADE;
DROP TABLE IF EXISTS lock_t2 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS t132_a CASCADE;
DROP TABLE IF EXISTS t132_b CASCADE;
CREATE TABLE t132_a (id INT, val INT);
INSERT INTO t132_a VALUES (1, 10), (2, 20);
CREATE TABLE t132_b (id INT, data TEXT);
INSERT INTO t132_b VALUES (1, 'x'), (2, 'y');

-- Execution: JOIN without alias + FOR UPDATE/SHARE of a table name
-- transformLockingClause skips join RTEs without alias
SELECT * FROM t132_a JOIN t132_b ON t132_a.id = t132_b.id FOR UPDATE OF t132_a;
SELECT * FROM t132_a JOIN t132_b ON t132_a.id = t132_b.id FOR SHARE OF t132_a;

-- Teardown
DROP TABLE IF EXISTS t132_a CASCADE;
DROP TABLE IF EXISTS t132_b CASCADE;

-- --- Test Case 3 ---
DROP TABLE IF EXISTS v21_132_a CASCADE;
DROP TABLE IF EXISTS v21_132_b CASCADE;
DROP TABLE IF EXISTS v21_132_c CASCADE;
CREATE TABLE v21_132_a (id integer PRIMARY KEY);
CREATE TABLE v21_132_b (id integer PRIMARY KEY);
CREATE TABLE v21_132_c (id integer PRIMARY KEY);
INSERT INTO v21_132_a VALUES (1);
INSERT INTO v21_132_b VALUES (1);
INSERT INTO v21_132_c VALUES (1);
SELECT *
FROM (v21_132_a JOIN v21_132_b USING (id))
JOIN v21_132_c USING (id)
FOR UPDATE OF v21_132_c;
DROP TABLE IF EXISTS v21_132_a CASCADE;
DROP TABLE IF EXISTS v21_132_b CASCADE;
DROP TABLE IF EXISTS v21_132_c CASCADE;

