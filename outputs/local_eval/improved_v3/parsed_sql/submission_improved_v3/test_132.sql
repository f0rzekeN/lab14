-- ===== Commit 132 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create base tables
DROP TABLE IF EXISTS t132_1 CASCADE;
DROP TABLE IF EXISTS t132_2 CASCADE;
DROP TABLE IF EXISTS t132_3 CASCADE;
CREATE TABLE t132_1 (id INT);
CREATE TABLE t132_2 (id INT);
CREATE TABLE t132_3 (id INT);
INSERT INTO t132_1 VALUES (1);
INSERT INTO t132_2 VALUES (1);
INSERT INTO t132_3 VALUES (1);

-- Execution 1: Standard join.
-- Creates an RTE_JOIN with alias == NULL, hitting the 'continue' skip logic.
-- Validates that the parser correctly finds and locks the base table t132_1.
SELECT *
FROM t132_1
JOIN t132_2 ON t132_1.id = t132_2.id
FOR UPDATE OF t132_1;

-- Execution 2: The exact bug scenario from the commit message.
-- The base table t132_3 is deliberately aliased as 'unnamed_join'.
-- The parser will encounter the unnamed join RTE first, skip it using the newly added code,
-- and successfully lock the base table aliased as 'unnamed_join'.
SELECT *
FROM t132_1
JOIN t132_2 ON t132_1.id = t132_2.id
JOIN t132_3 AS unnamed_join ON t132_1.id = unnamed_join.id
FOR UPDATE OF unnamed_join;

-- Teardown
DROP TABLE IF EXISTS t132_1 CASCADE;
DROP TABLE IF EXISTS t132_2 CASCADE;
DROP TABLE IF EXISTS t132_3 CASCADE;

