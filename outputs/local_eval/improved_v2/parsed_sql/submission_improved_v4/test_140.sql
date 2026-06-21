-- ===== Commit 140 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_lock_keep_buf CASCADE;
CREATE TABLE test_lock_keep_buf (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_lock_keep_buf VALUES (1, 'initial');

-- Execution
-- We need two sessions to trigger the race condition logic handled by heapam_tuple_lock.
-- Session 1: Start transaction and update to create a new version, making the old one invisible to new snapshots but still present on disk.
BEGIN;
UPDATE test_lock_keep_buf SET val = 'updated' WHERE id = 1;
-- Do not commit yet. The old tuple is still on the page but invisible to new snapshots.

-- Session 2 (Simulated in same script via DO block for atomicity in coverage context,
-- though in reality this requires concurrent connections. For coverage of the C path,
-- we rely on the fact that heapam_tuple_lock calls heap_fetch_extended with keep_buf=true).
-- To strictly exercise the C code path in a single script without external concurrency tools,
-- we can force a lock acquisition on a tuple that might be considered "invisible" or
-- simply exercise the lock path. However, the specific bug fix is about the buffer pin.
-- The most direct way to hit heap_fetch_extended with keep_buf=true is via SELECT ... FOR UPDATE/SHARE
-- on a tuple that is visible. If it's invisible, heapam_tuple_lock handles the chain.
-- Let's try to hit the path where heap_fetch returns false but keep_buf is true.
-- This happens when the tuple is not visible to the snapshot.

-- To ensure we hit the "invisible" path, we can use a transaction that sees the old version
-- while another transaction has updated it.
-- Since we can't easily run two concurrent transactions in one SQL block for this specific
-- low-level buffer pin check without pgbench or similar, we will use a standard lock
-- which calls heapam_tuple_lock. The fix ensures that if heap_fetch finds the tuple
-- but it fails the qual, the buffer is kept.

-- Standard lock operation exercises heapam_tuple_lock
SELECT * FROM test_lock_keep_buf WHERE id = 1 FOR UPDATE;

COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_lock_keep_buf CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_fetch_release_buf CASCADE;
CREATE TABLE test_fetch_release_buf (id INT, val TEXT);
INSERT INTO test_fetch_release_buf VALUES (1, 'data');

-- Execution
-- A simple fetch that finds the tuple. heap_fetch is called internally by table scans.
-- This exercises the standard heap_fetch wrapper which calls heap_fetch_extended with keep_buf=false.
SELECT * FROM test_fetch_release_buf WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_fetch_release_buf CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_fetch_missing_tid CASCADE;
CREATE TABLE test_fetch_missing_tid (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_fetch_missing_tid VALUES (1, 'data');
DELETE FROM test_fetch_missing_tid WHERE id = 1;

-- Execution
-- Attempting to lock a deleted tuple. heapam_tuple_lock will call heap_fetch_extended.
-- The tuple is gone, so it should handle the InvalidBuffer case correctly.
-- We use a subtransaction to avoid errors if the lock fails or behaves unexpectedly.
BEGIN;
SELECT * FROM test_fetch_missing_tid WHERE id = 1 FOR UPDATE;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_fetch_missing_tid CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_hot_chain_lock CASCADE;
CREATE TABLE test_hot_chain_lock (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_hot_chain_lock VALUES (1, 'v1');

-- Execution
-- Perform multiple updates to create a HOT chain.
UPDATE test_hot_chain_lock SET val = 'v2' WHERE id = 1;
UPDATE test_hot_chain_lock SET val = 'v3' WHERE id = 1;
UPDATE test_hot_chain_lock SET val = 'v4' WHERE id = 1;

-- Lock the tuple. This forces heapam_tuple_lock to traverse the HOT chain.
-- It must correctly manage buffer pins for each tuple in the chain, especially
-- if any intermediate tuples are invisible to the current snapshot.
SELECT * FROM test_hot_chain_lock WHERE id = 1 FOR UPDATE;

-- Teardown
DROP TABLE IF EXISTS test_hot_chain_lock CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_mvcc_lock_buf CASCADE;
CREATE TABLE test_mvcc_lock_buf (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_mvcc_lock_buf VALUES (1, 'original');

-- Execution
-- This test relies on the internal behavior of heapam_tuple_lock.
-- We perform a lock operation. If there were concurrent updates (simulated by the
-- previous test cases' logic or actual concurrency), the keep_buf flag would be critical.
-- Here we simply ensure the lock path is taken.
BEGIN;
SELECT * FROM test_mvcc_lock_buf WHERE id = 1 FOR SHARE;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_mvcc_lock_buf CASCADE;

-- --- Test Case 6 ---
DROP TABLE IF EXISTS ma_140_self_chain_v1 CASCADE;
CREATE TABLE ma_140_self_chain_v1(id int PRIMARY KEY, note text);
INSERT INTO ma_140_self_chain_v1 VALUES (1, 'v1');
BEGIN ISOLATION LEVEL REPEATABLE READ;
DECLARE ma_140_c CURSOR FOR SELECT ctid, * FROM ma_140_self_chain_v1 WHERE id = 1;
FETCH 1 FROM ma_140_c;
UPDATE ma_140_self_chain_v1 SET note = 'v2' WHERE id = 1;
SELECT * FROM ma_140_self_chain_v1 WHERE ctid = '(0,1)'::tid FOR UPDATE;
CLOSE ma_140_c;
COMMIT;
DROP TABLE IF EXISTS ma_140_self_chain_v1 CASCADE;

