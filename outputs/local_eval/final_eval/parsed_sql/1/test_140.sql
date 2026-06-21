-- ===== Commit 140 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);

-- Execution: Simple fetch that succeeds
SELECT * FROM test_t1 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT PRIMARY KEY);
INSERT INTO test_t2 VALUES (1);

-- Execution: Use FOR UPDATE to trigger tuple locking and invisible tuple path
BEGIN;
SELECT * FROM test_t2 WHERE id = 1 FOR UPDATE;
-- In another session, this would trigger the keep_buf path; simulate with a subtransaction
SAVEPOINT sp;
UPDATE test_t2 SET id = 2 WHERE id = 1;
ROLLBACK TO sp;
SELECT * FROM test_t2 WHERE id = 1 FOR UPDATE;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT);
INSERT INTO test_t4 VALUES (1);

-- Execution: Simulate EvalPlanQualFetch by using FOR UPDATE with a concurrent update
BEGIN;
UPDATE test_t4 SET id = 2 WHERE id = 1;
-- In same transaction, try to lock the old tuple version
SELECT * FROM test_t4 WHERE id = 1 FOR UPDATE;  -- Should trigger keep_buf path
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT);
INSERT INTO test_t5 VALUES (1);
DELETE FROM test_t5 WHERE id = 1;

-- Execution: Fetch a non-existent TID (should return false with InvalidBuffer)
SELECT * FROM test_t5 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

-- --- Test Case 5 ---
CREATE TABLE test_heapam_lock (id int PRIMARY KEY, val int);
INSERT INTO test_heapam_lock VALUES (1, 0);

-- Session 1:
-- BEGIN;
-- UPDATE test_heapam_lock SET val = val + 1 WHERE id = 1;
-- (do not commit yet)

-- Session 2:
-- BEGIN ISOLATION LEVEL READ COMMITTED;
-- SELECT * FROM test_heapam_lock WHERE id = 1 FOR UPDATE;
-- This will block until Session 1 commits, then return the updated row.
-- Under buggy code, the server might crash after Session 1 commits.

DROP TABLE test_heapam_lock;

-- --- Test Case 6 ---
CREATE TABLE test_heapam_lock2 (id int PRIMARY KEY, val int);
INSERT INTO test_heapam_lock2 VALUES (1, 0);

-- Session 1:
-- BEGIN;
-- DELETE FROM test_heapam_lock2 WHERE id = 1;
-- (do not commit yet)

-- Session 2:
-- BEGIN ISOLATION LEVEL REPEATABLE READ;
-- SELECT * FROM test_heapam_lock2 WHERE id = 1 FOR UPDATE;
-- This will block until Session 1 commits.
-- After commit, the FOR UPDATE should raise a serialization error without crashing.

DROP TABLE test_heapam_lock2;

-- --- Test Case 7 ---
DROP TABLE IF EXISTS probe_140_ctid_chain CASCADE;
CREATE TABLE probe_140_ctid_chain (id integer primary key, val integer, payload text) WITH (fillfactor = 50);
INSERT INTO probe_140_ctid_chain VALUES (1, 0, repeat('a', 100));
BEGIN;
CREATE TEMP TABLE probe_140_old_tid AS SELECT ctid AS tid FROM probe_140_ctid_chain WHERE id = 1;
UPDATE probe_140_ctid_chain SET val = 1, payload = repeat('b', 1000) WHERE id = 1;
UPDATE probe_140_ctid_chain SET val = 2, payload = repeat('c', 1000) WHERE id = 1;
SELECT * FROM probe_140_ctid_chain WHERE ctid = (SELECT tid FROM probe_140_old_tid) FOR UPDATE;
COMMIT;
DROP TABLE IF EXISTS probe_140_ctid_chain CASCADE;

