-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_heap_delete_vm CASCADE;
CREATE TABLE test_heap_delete_vm (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_vm VALUES (1, 'initial');

-- Execution: Simulate a scenario where heap_delete() must re-check PageIsAllVisible after buffer lock is re-acquired.
-- Use a concurrent session to set the page all visible while the delete is in progress.
BEGIN;
DELETE FROM test_heap_delete_vm WHERE id = 1;
-- In another session, run: VACUUM test_heap_delete_vm; to mark page all visible
-- Then commit the delete
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_vm CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_heap_delete_restart CASCADE;
CREATE TABLE test_heap_delete_restart (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_restart VALUES (1, 'data');

-- Execution: Trigger a scenario where the delete must restart due to VM page not pinned and page becoming all visible.
-- Use concurrent updates to force the xmax change and VM visibility change.
BEGIN;
DELETE FROM test_heap_delete_restart WHERE id = 1;
-- In another session, update the tuple to change xmax and then VACUUM to make page all visible
-- The delete will detect the condition and goto l1
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_restart CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_heap_delete_wait CASCADE;
CREATE TABLE test_heap_delete_wait (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_wait VALUES (1, 'locked');

-- Execution: Create a scenario where the delete waits for a concurrent transaction and then must restart due to VM page visibility change.
-- Session 1: BEGIN; UPDATE test_heap_delete_wait SET val = 'updated' WHERE id = 1; (hold lock)
-- Session 2: BEGIN; DELETE FROM test_heap_delete_wait WHERE id = 1; (will wait)
-- Session 1: COMMIT; (release lock)
-- Session 2: The delete will detect the VM condition and restart
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_wait CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_heap_delete_visible CASCADE;
CREATE TABLE test_heap_delete_visible (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_visible VALUES (1, 'visible');

-- Execution: Force the page to be all visible before the delete, then delete without pinning VM.
-- Use VACUUM to mark the page all visible, then delete in a transaction that doesn't pin VM.
VACUUM test_heap_delete_visible;
BEGIN;
DELETE FROM test_heap_delete_visible WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_visible CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_heap_delete_concurrent CASCADE;
CREATE TABLE test_heap_delete_concurrent (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_concurrent VALUES (1, 'concurrent');

-- Execution: Simulate concurrent updates that cause multiple retries, with VM visibility changing.
-- Session 1: BEGIN; UPDATE test_heap_delete_concurrent SET val = 'a' WHERE id = 1;
-- Session 2: BEGIN; DELETE FROM test_heap_delete_concurrent WHERE id = 1; (will wait and retry)
-- Session 1: UPDATE test_heap_delete_concurrent SET val = 'b' WHERE id = 1; (change xmax again)
-- Session 1: COMMIT;
-- Session 2: The delete will retry and may encounter VM visibility change
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_delete_concurrent CASCADE;

-- --- Test Case 6 ---
CREATE TABLE t1 (id integer, data text); INSERT INTO t1 VALUES (1, 'hello'); DELETE FROM t1 WHERE id = 1; DROP TABLE t1;

-- --- Test Case 7 ---
CREATE TABLE t2 (id integer, data text); INSERT INTO t2 VALUES (1, 'world'); VACUUM t2; DELETE FROM t2 WHERE id = 1; DROP TABLE t2;

-- --- Test Case 8 ---
CREATE TABLE t3 (id integer); INSERT INTO t3 SELECT generate_series(1,10); DELETE FROM t3 WHERE id = 5; DROP TABLE t3;

-- --- Test Case 9 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
DROP TABLE IF EXISTS probe_125_multixact CASCADE;
CREATE TABLE probe_125_multixact (id integer primary key, payload text);
INSERT INTO probe_125_multixact VALUES (1, 'hold');
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT id FROM probe_125_multixact WHERE id = 1 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT id FROM probe_125_multixact WHERE id = 1 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
SELECT pg_sleep(0.25);
DELETE FROM probe_125_multixact WHERE id = 1;
DROP TABLE IF EXISTS probe_125_multixact CASCADE;

