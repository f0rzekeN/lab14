-- ===== Commit 115 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_visible_lsn CASCADE;
CREATE TABLE test_visible_lsn (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_visible_lsn SELECT generate_series(1,1000), 'data';
-- Ensure visibility map is updated by vacuuming
VACUUM test_visible_lsn;
-- Simulate a checkpoint to force WAL replay
CHECKPOINT;
-- Execution: Update a row to generate WAL, then crash and recover (simulated by restart)
UPDATE test_visible_lsn SET val = 'updated' WHERE id = 1;
CHECKPOINT;
-- Teardown
DROP TABLE IF EXISTS test_visible_lsn CASCADE;

-- --- Test Case 2 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET wal_log_hints = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SHOW wal_log_hints;
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 2000) AS g;
CHECKPOINT;
VACUUM probe_115_visible;
\! pg_ctl restart -D "$PGDATA" -m immediate -w
\connect :DBNAME
SELECT count(*) FROM probe_115_visible;
DROP TABLE IF EXISTS probe_115_visible CASCADE;
ALTER SYSTEM RESET wal_log_hints;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

