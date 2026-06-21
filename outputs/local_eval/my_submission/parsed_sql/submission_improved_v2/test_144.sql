-- ===== Commit 144 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===: Create a simple table to ensure WAL activity
CREATE TABLE test_init (id INT);
INSERT INTO test_init VALUES (1);

-- === Main Test ===: Perform a clean shutdown and restart (simulated via pg_ctl restart in test harness)
-- This test targets the code path where ControlFile->state == DB_SHUTDOWNED and no recovery signal file exists,
-- so InRecovery remains false and the InitWalRecovery block is skipped.
-- The SQL itself is a simple SELECT to verify the database is operational after restart.
SELECT * FROM test_init WHERE id = 1;

-- === Cleanup ===

-- --- Test Case 2 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET restore_command = 'false';
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
CHECKPOINT;
\! touch "$PGDATA/recovery.signal"
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
ALTER SYSTEM RESET restore_command;

-- --- Test Case 3 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
ALTER SYSTEM RESET restore_command;
SELECT pg_reload_conf();
CHECKPOINT;
\! touch "$PGDATA/standby.signal"
\! pg_ctl restart -D "$PGDATA" -w
\! pg_ctl promote -D "$PGDATA" -w
\connect :DBNAME

