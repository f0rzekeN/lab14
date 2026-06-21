-- ===== Commit 132 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 VALUES (1, 10);
INSERT INTO test_t2 VALUES (1, 20);

-- Execution
-- The join (test_t1 JOIN test_t2 ON ...) creates a join RTE.
-- Without an alias, it gets 'unnamed_join'.
-- We alias test_t1 as 'unnamed_join'.
-- The FOR UPDATE clause targets 'unnamed_join'.
-- The fix ensures the join RTE is skipped, and the base relation test_t1 (aliased as unnamed_join) is locked.
BEGIN;
SELECT * FROM test_t1 JOIN test_t2 ON test_t1.id = test_t2.id AS unnamed_join FOR UPDATE OF unnamed_join;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 VALUES (1, 10);
INSERT INTO test_t2 VALUES (1, 20);

-- Execution
-- Simple join without alias. The join RTE has alias == NULL.
-- We try to lock a specific table 'test_t1'.
-- The code should skip the join RTE and find test_t1.
BEGIN;
SELECT * FROM test_t1 JOIN test_t2 ON test_t1.id = test_t2.id FOR UPDATE OF test_t1;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 VALUES (1, 10);
INSERT INTO test_t2 VALUES (1, 20);

-- Execution
-- Join USING creates a join_using_alias (usually the column name or 'unnamed_join' depending on version/context, but specifically handled in transformLockingClause).
-- Attempting to lock the join itself should fail with "join cannot be locked" rather than "relation not found" if the alias matching logic is correct.
-- Note: In PG, locking a join directly is not allowed. This test verifies the error path or correct skipping.
BEGIN;
-- This should fail because you cannot lock a join result directly.
-- The fix ensures that if we were looking for a relation named after the join_using_alias, we don't mistakenly find the join RTE if it's not lockable, or we get the right error.
-- However, the primary fix is about skipping join RTEs without aliases to find base relations.
-- Let's try to lock a base relation in a USING join to ensure the join RTE is skipped.
SELECT * FROM test_t1 JOIN test_t2 USING (id) FOR UPDATE OF test_t1;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
CREATE TABLE test_t3 (id INT, val INT);
INSERT INTO test_t1 VALUES (1, 10);
INSERT INTO test_t2 VALUES (1, 20);
INSERT INTO test_t3 VALUES (1, 30);

-- Execution
-- Complex join: (t1 JOIN t2) JOIN t3.
-- The inner join (t1 JOIN t2) has no alias, so it gets 'unnamed_join'.
-- We alias t1 as 'my_alias'.
-- We lock 'my_alias'. The code should skip the inner join RTE and the outer join RTE and find t1.
BEGIN;
SELECT * FROM (test_t1 JOIN test_t2 ON test_t1.id = test_t2.id) JOIN test_t3 ON test_t2.id = test_t3.id AS my_alias FOR UPDATE OF my_alias;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t1 (id INT, val INT);
CREATE TABLE test_t2 (id INT, val INT);
INSERT INTO test_t1 VALUES (1, 10);
INSERT INTO test_t2 VALUES (1, 20);

-- Execution
-- t1 is aliased as 'unnamed_join'.
-- The join (t1 JOIN t2) has no alias, so its eref->aliasname is 'unnamed_join'.
-- Without the fix, the join RTE might be matched first (depending on scan order) and cause an error or incorrect locking.
-- With the fix, the join RTE is skipped, and t1 is found.
BEGIN;
SELECT * FROM test_t1 AS unnamed_join JOIN test_t2 ON test_t1.id = test_t2.id FOR UPDATE OF unnamed_join;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 6 ---
DROP TABLE IF EXISTS ma_132_a CASCADE;
DROP TABLE IF EXISTS ma_132_b CASCADE;
DROP TABLE IF EXISTS ma_132_c CASCADE;
CREATE TABLE ma_132_a (id int PRIMARY KEY);
CREATE TABLE ma_132_b (id int PRIMARY KEY);
CREATE TABLE ma_132_c (id int PRIMARY KEY);
INSERT INTO ma_132_a VALUES (1), (2);
INSERT INTO ma_132_b VALUES (1), (2);
INSERT INTO ma_132_c VALUES (1), (2);
SELECT *
FROM ma_132_a
JOIN ma_132_b USING (id)
JOIN ma_132_c USING (id)
FOR UPDATE OF ma_132_c;
DROP TABLE IF EXISTS ma_132_a CASCADE;
DROP TABLE IF EXISTS ma_132_b CASCADE;
DROP TABLE IF EXISTS ma_132_c CASCADE;

