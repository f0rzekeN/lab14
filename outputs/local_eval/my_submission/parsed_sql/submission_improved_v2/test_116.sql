-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===: Create a table
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

-- === Main Test ===: Create a function with a syntax error in a normal session (has ActivePortal)
CREATE OR REPLACE FUNCTION test_bad_func() RETURNS INT AS $$
BEGIN
    -- Syntax error: missing semicolon
    RETURN 1
END;
$$ LANGUAGE plpgsql;

-- === Cleanup ===
DROP FUNCTION IF EXISTS test_bad_func() CASCADE;
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

-- --- Test Case 2 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
SELECT current_database() AS srcdb \gset
SELECT current_user AS repluser \gset
\setenv PGDATA :data_directory

ALTER SYSTEM SET wal_level = logical;
ALTER SYSTEM SET max_replication_slots = 8;
ALTER SYSTEM SET max_wal_senders = 8;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';
\! pg_ctl restart -D "$PGDATA" -w

\connect :srcdb
DROP SUBSCRIPTION IF EXISTS probe_116_val_sub;
DROP PUBLICATION IF EXISTS probe_116_val_pub;
SELECT pg_drop_replication_slot('probe_116_val_slot')
WHERE EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'probe_116_val_slot');
DROP TABLE IF EXISTS probe_116_val_pubtab CASCADE;
DROP DATABASE IF EXISTS probe_116_val_subdb WITH (FORCE);

CREATE TABLE probe_116_val_pubtab (id integer PRIMARY KEY, payload text);
CREATE PUBLICATION probe_116_val_pub FOR TABLE probe_116_val_pubtab;
SELECT pg_create_logical_replication_slot('probe_116_val_slot', 'pgoutput');
CREATE DATABASE probe_116_val_subdb;

\connect probe_116_val_subdb
SET check_function_bodies = off;
CREATE TABLE probe_116_val_pubtab (id integer PRIMARY KEY, payload text);
CREATE OR REPLACE FUNCTION probe_116_bad_sql(integer)
RETURNS integer
LANGUAGE SQL
AS $$
  SELECT $1 + ;
$$;
CREATE OR REPLACE FUNCTION probe_116_call_validator()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  PERFORM pg_catalog.fmgr_sql_validator('public.probe_116_bad_sql(integer)'::regprocedure::oid);
  RETURN NEW;
END
$$;
CREATE TRIGGER probe_116_before_insert
BEFORE INSERT ON probe_116_val_pubtab
FOR EACH ROW EXECUTE FUNCTION probe_116_call_validator();
ALTER TABLE probe_116_val_pubtab ENABLE ALWAYS TRIGGER probe_116_before_insert;

\set connstr 'host=' :HOST ' port=' :PORT ' dbname=' :srcdb ' user=' :repluser
CREATE SUBSCRIPTION probe_116_val_sub
CONNECTION :'connstr'
PUBLICATION probe_116_val_pub
WITH (copy_data = false, create_slot = false, slot_name = 'probe_116_val_slot');

\connect :srcdb
INSERT INTO probe_116_val_pubtab VALUES (1, 'fire validator in apply worker');
SELECT pg_sleep(3.0);

\connect probe_116_val_subdb
ALTER SUBSCRIPTION probe_116_val_sub DISABLE;
DROP SUBSCRIPTION probe_116_val_sub;

\connect :srcdb
DROP PUBLICATION IF EXISTS probe_116_val_pub;
DROP TABLE IF EXISTS probe_116_val_pubtab CASCADE;
SELECT pg_drop_replication_slot('probe_116_val_slot')
WHERE EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'probe_116_val_slot');
DROP DATABASE IF EXISTS probe_116_val_subdb WITH (FORCE);
ALTER SYSTEM RESET wal_level;
ALTER SYSTEM RESET max_replication_slots;
ALTER SYSTEM RESET max_wal_senders;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

