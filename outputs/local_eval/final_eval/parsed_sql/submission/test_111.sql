-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_multi CASCADE;
CREATE TABLE test_multi (id INT PRIMARY KEY, val INT);
INSERT INTO test_multi VALUES (1, 100), (2, 200);

-- Execution: Use Savepoint to simulate multiple subtransactions acquiring and upgrading locks
BEGIN;
SELECT * FROM test_multi WHERE id = 1 FOR KEY SHARE;
SAVEPOINT s1;
SELECT * FROM test_multi WHERE id = 1 FOR SHARE;
SAVEPOINT s2;
SELECT * FROM test_multi WHERE id = 1 FOR NO KEY UPDATE;
SAVEPOINT s3;
UPDATE test_multi SET val = val + 1 WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_multi CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS t_fk CASCADE;
DROP TABLE IF EXISTS t_pk CASCADE;
CREATE TABLE t_pk (id INT PRIMARY KEY, val TEXT);
CREATE TABLE t_fk (fk_id INT REFERENCES t_pk(id) ON UPDATE CASCADE, info TEXT);
INSERT INTO t_pk VALUES (1, 'parent_val');
INSERT INTO t_fk VALUES (1, 'child_val');

-- Execution: Foreign key checks acquire KEY SHARE locks, combined with explicit updates to generate MultiXacts
BEGIN;
SELECT * FROM t_pk WHERE id = 1 FOR KEY SHARE;
SAVEPOINT sp1;
INSERT INTO t_fk VALUES (1, 'new_child');
SAVEPOINT sp2;
UPDATE t_pk SET val = 'new_parent_val' WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS t_fk CASCADE;
DROP TABLE IF EXISTS t_pk CASCADE;

