-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a function with an intentional syntax error to invoke the parser error context callback
CREATE OR REPLACE FUNCTION fn_syntax_err_normal() RETURNS INT LANGUAGE SQL AS $$
  -- Intentional syntax error below to trigger match_prosrc_to_query
  SELECT * FROM ;
$$;

-- Teardown: Clean up the broken function if it somehow survived (it shouldn't)
DROP FUNCTION IF EXISTS fn_syntax_err_normal();

-- --- Test Case 2 ---
-- Export standard connection variables so the shell can safely reconnect
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
SELECT current_database() AS curr_db \gset
SELECT current_user AS repl_usr \gset
\setenv PGDATA :data_directory

-- Smart wrapper: only alter and restart if wal_level is NOT already logical
\! bash -c 'if [ "$(psql -qtAX -c "show wal_level")" != "logical" ]; then psql -c "ALTER SYSTEM SET wal_level = logical;" -c "ALTER SYSTEM SET max_replication_slots = 8;" -c "ALTER SYSTEM SET max_wal_senders = 8;"; pg_ctl restart -D "$PGDATA" -m fast -w; fi'

-- Setup Logical Replication Environment
\connect :curr_db
DROP SUBSCRIPTION IF EXISTS sub_bad_syntax;
DROP PUBLICATION IF EXISTS pub_bad_syntax;
SELECT pg_drop_replication_slot('slot_bad_syntax') WHERE EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'slot_bad_syntax');
DROP TABLE IF EXISTS tb_repl_pub CASCADE;
DROP DATABASE IF EXISTS db_repl_sub WITH (FORCE);

-- Configure Publisher
CREATE TABLE tb_repl_pub (pk INT PRIMARY KEY, info TEXT);
CREATE PUBLICATION pub_bad_syntax FOR TABLE tb_repl_pub;
SELECT pg_create_logical_replication_slot('slot_bad_syntax', 'pgoutput');
CREATE DATABASE db_repl_sub;

-- Configure Subscriber
\connect db_repl_sub
SET check_function_bodies = off;
CREATE TABLE tb_repl_pub (pk INT PRIMARY KEY, info TEXT);

-- Create a broken function (won't be validated immediately due to check_function_bodies=off)
CREATE OR REPLACE FUNCTION fn_invalid_sql_worker(int) RETURNS int LANGUAGE SQL AS $$
  SELECT $1 + * ERROR_HERE;
$$;

-- Create a trigger function that explicitly validates the broken function
CREATE OR REPLACE FUNCTION trg_invoke_validator() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  -- This validation call inside the apply worker triggers the syntax error crash path
  PERFORM pg_catalog.fmgr_sql_validator('public.fn_invalid_sql_worker(integer)'::regprocedure::oid);
  RETURN NEW;
END
$$;

-- Attach it as an ALWAYS trigger so the replication worker executes it
CREATE TRIGGER trg_repl_before_ins
BEFORE INSERT ON tb_repl_pub
FOR EACH ROW EXECUTE FUNCTION trg_invoke_validator();
ALTER TABLE tb_repl_pub ENABLE ALWAYS TRIGGER trg_repl_before_ins;

-- Connect the subscription
\set connstr 'host=' :HOST ' port=' :PORT ' dbname=' :curr_db ' user=' :repl_usr
CREATE SUBSCRIPTION sub_bad_syntax CONNECTION :'connstr' PUBLICATION pub_bad_syntax WITH (copy_data = false, create_slot = false, slot_name = 'slot_bad_syntax');

-- Execution: Insert on publisher, which pushes to subscriber, fires trigger, and hits the ActivePortal==NULL branch
\connect :curr_db
INSERT INTO tb_repl_pub VALUES (999, 'trigger worker parsing bug');
-- Allow some time for the replication worker to fetch the WAL and hit the elog error
SELECT pg_sleep(3.0);

-- Teardown and Cleanup
\connect db_repl_sub
ALTER SUBSCRIPTION sub_bad_syntax DISABLE;
DROP SUBSCRIPTION sub_bad_syntax;

\connect :curr_db
DROP PUBLICATION IF EXISTS pub_bad_syntax;
DROP TABLE IF EXISTS tb_repl_pub CASCADE;
SELECT pg_drop_replication_slot('slot_bad_syntax') WHERE EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'slot_bad_syntax');
DROP DATABASE IF EXISTS db_repl_sub WITH (FORCE);

-- Reset configurations just in case they were altered
ALTER SYSTEM RESET wal_level;
ALTER SYSTEM RESET max_replication_slots;
ALTER SYSTEM RESET max_wal_senders;

