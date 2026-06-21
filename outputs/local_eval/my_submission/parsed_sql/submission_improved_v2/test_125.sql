-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_heap_delete_visible (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_delete_visible VALUES (1, 'visible');

-- === Main Test ===: Force the page to be all visible before the delete, then delete without pinning VM.
-- Use VACUUM to mark the page all visible, then delete in a transaction that doesn't pin VM.
VACUUM test_heap_delete_visible;
BEGIN;
DELETE FROM test_heap_delete_visible WHERE id = 1;
COMMIT;

-- === Cleanup ===

-- --- Test Case 2 ---
CREATE TABLE t1 (id integer, data text); INSERT INTO t1 VALUES (1, 'hello'); DELETE FROM t1 WHERE id = 1; DROP TABLE t1;

-- --- Test Case 3 ---
CREATE TABLE t2 (id integer, data text); INSERT INTO t2 VALUES (1, 'world'); VACUUM t2; DELETE FROM t2 WHERE id = 1; DROP TABLE t2;

-- --- Test Case 4 ---
CREATE TABLE t3 (id integer); INSERT INTO t3 SELECT generate_series(1,10); DELETE FROM t3 WHERE id = 5; DROP TABLE t3;

-- --- Test Case 5 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
CREATE TABLE probe_125_multixact (id integer primary key, payload text);
INSERT INTO probe_125_multixact VALUES (1, 'hold');
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT id FROM probe_125_multixact WHERE id = 1 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT id FROM probe_125_multixact WHERE id = 1 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
SELECT pg_sleep(0.25);
DELETE FROM probe_125_multixact WHERE id = 1;

-- --- Test Case 6 ---
CREATE TABLE t125_assert (id int);
INSERT INTO t125_assert VALUES (1),(2),(3);
DELETE FROM t125_assert WHERE id=2;

