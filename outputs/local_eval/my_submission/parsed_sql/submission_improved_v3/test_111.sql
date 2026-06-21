-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE TABLE tb_mx_concurrent (pk INT PRIMARY KEY, payload TEXT);
INSERT INTO tb_mx_concurrent VALUES (99, 'initial');

-- Execution: sequential updates in a transaction
BEGIN;
UPDATE tb_mx_concurrent SET payload = 'first update' WHERE pk = 99;
UPDATE tb_mx_concurrent SET payload = 'second update' WHERE pk = 99;
COMMIT;

-- Teardown
DROP TABLE tb_mx_concurrent CASCADE;

-- --- Test Case 2 ---
-- Setup
CREATE TABLE tb_mx_multi (pk integer primary key, info text) WITH (fillfactor = 75);
INSERT INTO tb_mx_multi VALUES (101, 'base payload');

-- Execution: Create multiple lockers using savepoints
BEGIN;
UPDATE tb_mx_multi SET info = 'update1' WHERE pk = 101;
SAVEPOINT sp1;
SELECT * FROM tb_mx_multi FOR SHARE;
SAVEPOINT sp2;
SELECT * FROM tb_mx_multi FOR SHARE;
RELEASE SAVEPOINT sp1;
UPDATE tb_mx_multi SET info = 'update2' WHERE pk = 101;
COMMIT;

-- Teardown
DROP TABLE tb_mx_multi CASCADE;

-- --- Test Case 3 ---
-- Setup
CREATE TABLE tb_mx_isolation (id INT PRIMARY KEY, data TEXT);
INSERT INTO tb_mx_isolation VALUES (1, 'test'), (2, 'test2');

-- Test 1: Read Committed with multiple shared locks
SET transaction_isolation = 'read committed';
BEGIN;
SELECT * FROM tb_mx_isolation WHERE id = 1 FOR SHARE;
SELECT * FROM tb_mx_isolation WHERE id = 1 FOR SHARE;
COMMIT;

-- Test 2: Repeatable Read with exclusive and shared locks
SET transaction_isolation = 'repeatable read';
BEGIN;
SELECT * FROM tb_mx_isolation WHERE id = 2 FOR UPDATE;
SAVEPOINT sp;
SELECT * FROM tb_mx_isolation WHERE id = 2 FOR SHARE;
ROLLBACK TO sp;
COMMIT;

-- Reset
RESET transaction_isolation;

-- Teardown
DROP TABLE tb_mx_isolation CASCADE;

-- --- Test Case 4 ---
-- Setup
CREATE TABLE tb_mx_nowait (key INT PRIMARY KEY, val TEXT);
INSERT INTO tb_mx_nowait SELECT i, 'val'||i FROM generate_series(1, 10) i;

-- Test NOWAIT behavior with exception handling
DO $$
DECLARE
    locked_key INT;
BEGIN
    -- Get an exclusive lock
    SELECT key INTO locked_key FROM tb_mx_nowait WHERE key = 5 FOR UPDATE;

    -- Try to get another lock (should succeed since we already have it)
    SELECT * FROM tb_mx_nowait WHERE key = 5 FOR UPDATE NOWAIT;

    -- Try to get lock on different row with NOWAIT
    BEGIN
        SELECT * FROM tb_mx_nowait WHERE key = 6 FOR UPDATE NOWAIT;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected lock conflict: %', SQLERRM;
    END;
END $$;

-- Teardown
DROP TABLE tb_mx_nowait CASCADE;

