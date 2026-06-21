-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET track_commit_timestamp = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SHOW track_commit_timestamp;
DROP TABLE IF EXISTS v21_148_restart_subxact CASCADE;
CREATE TABLE v21_148_restart_subxact (id integer);
BEGIN;
INSERT INTO v21_148_restart_subxact VALUES (1);
SAVEPOINT v21_148_sp1;
INSERT INTO v21_148_restart_subxact VALUES (2);
SAVEPOINT v21_148_sp2;
INSERT INTO v21_148_restart_subxact VALUES (3);
RELEASE SAVEPOINT v21_148_sp2;
RELEASE SAVEPOINT v21_148_sp1;
COMMIT;
SELECT pg_xact_commit_timestamp(xmin) FROM v21_148_restart_subxact;
DROP TABLE IF EXISTS v21_148_restart_subxact CASCADE;
ALTER SYSTEM RESET track_commit_timestamp;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

