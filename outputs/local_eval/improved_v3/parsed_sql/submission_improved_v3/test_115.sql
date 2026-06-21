-- ===== Commit 115 =====
-- Source:  - 

-- --- Test Case 1 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory

-- Apply settings and cleanly restart to ensure wal_log_hints takes effect
ALTER SYSTEM SET wal_log_hints = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -m fast -w
\connect :DBNAME

-- Generate Heap Visibility WAL records
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 2000) AS g;
CHECKPOINT;
VACUUM probe_115_visible;

-- Crash the database to force Crash Recovery upon next restart
\! pg_ctl restart -D "$PGDATA" -m immediate -w
\connect :DBNAME

-- Teardown and reset system configurations
SELECT count(*) FROM probe_115_visible;
DROP TABLE IF EXISTS probe_115_visible CASCADE;
ALTER SYSTEM RESET wal_log_hints;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

