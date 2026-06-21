-- ===== Commit 132 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE t132_a (id INT, val INT);
INSERT INTO t132_a VALUES (1, 10), (2, 20);
CREATE TABLE t132_b (id INT, data TEXT);
INSERT INTO t132_b VALUES (1, 'x'), (2, 'y');

-- === Main Test ===: JOIN without alias + FOR UPDATE/SHARE of a table name
-- transformLockingClause skips join RTEs without alias
SELECT * FROM t132_a JOIN t132_b ON t132_a.id = t132_b.id FOR UPDATE OF t132_a;
SELECT * FROM t132_a JOIN t132_b ON t132_a.id = t132_b.id FOR SHARE OF t132_a;

-- === Cleanup ===

-- --- Test Case 2 ---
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

