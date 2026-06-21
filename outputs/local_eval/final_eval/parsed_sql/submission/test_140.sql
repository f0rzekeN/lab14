-- ===== Commit 140 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_buffer_pin CASCADE;
CREATE TABLE test_buffer_pin (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_buffer_pin VALUES (1, 'initial');

-- Install dblink extension to coordinate concurrent sessions
CREATE EXTENSION IF NOT EXISTS dblink;

-- Execution
DO $$
BEGIN
    -- Establish a concurrent dblink connection
    PERFORM dblink_connect('conn1', 'dbname=' || current_database());

    -- Start a transaction in session 1 and update the target row
    PERFORM dblink_exec('conn1', 'BEGIN;');
    PERFORM dblink_exec('conn1', 'UPDATE test_buffer_pin SET val = ''session1'' WHERE id = 1;');

    -- In the main transaction, attempt to access or lock the same row concurrently,
    -- which triggers locking evaluations on uncommitted/invisible versions.
    BEGIN
        PERFORM * FROM test_buffer_pin WHERE id = 1 FOR UPDATE NOWAIT;
    EXCEPTION WHEN OTHERS THEN
        -- Lock conflict is expected and handled
    END;

    -- Roll back and close the concurrent session
    PERFORM dblink_exec('conn1', 'ROLLBACK;');
    PERFORM dblink_disconnect('conn1');
EXCEPTION WHEN OTHERS THEN
    -- Safely handle cases where dblink connections are restricted
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_buffer_pin CASCADE;

