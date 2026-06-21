-- ===== Commit 132 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS unnamed_join CASCADE;
CREATE TABLE t1 (a INT);
CREATE TABLE unnamed_join (b INT);
INSERT INTO t1 VALUES (1);
INSERT INTO unnamed_join VALUES (1);

-- Execution
-- Test FOR UPDATE referencing a base table named unnamed_join joined with another table
SELECT * FROM t1 JOIN unnamed_join ON (t1.a = unnamed_join.b) FOR UPDATE OF unnamed_join;

-- Test FOR UPDATE with a cross join and an explicit alias matching the unnamed_join pattern
SELECT * FROM t1 CROSS JOIN t1 AS unnamed_join FOR UPDATE OF unnamed_join;

-- Teardown
DROP TABLE IF EXISTS t1 CASCADE;
DROP TABLE IF EXISTS unnamed_join CASCADE;

