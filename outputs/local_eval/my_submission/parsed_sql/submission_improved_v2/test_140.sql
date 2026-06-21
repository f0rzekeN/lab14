-- ===== Commit 140 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_t4_u140_0 (id INT);
INSERT INTO test_t4_u140_0 VALUES (1);

-- === Main Test ===: Simulate EvalPlanQualFetch by using FOR UPDATE with a concurrent update
BEGIN;
UPDATE test_t4_u140_0 SET id = 2 WHERE id = 1;
-- In same transaction, try to lock the old tuple version
SELECT * FROM test_t4_u140_0 WHERE id = 1 FOR UPDATE;  -- Should trigger keep_buf path
COMMIT;

-- === Cleanup ===

-- --- Test Case 2 ---
CREATE TABLE test_heapam_lock (id int PRIMARY KEY, val int);
INSERT INTO test_heapam_lock VALUES (1, 0);

-- === Transaction Block 1 ===
-- BEGIN;
-- UPDATE test_heapam_lock SET val = val + 1 WHERE id = 1;
-- (do not commit yet)

-- === Transaction Block 2 ===
-- BEGIN ISOLATION LEVEL READ COMMITTED;
-- SELECT * FROM test_heapam_lock WHERE id = 1 FOR UPDATE;
-- This will block until Session 1 commits, then return the updated row.
-- Under buggy code, the server might crash after Session 1 commits.

