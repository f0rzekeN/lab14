-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE TABLE session_cleanup_logs (session_id INT PRIMARY KEY, status TEXT);
INSERT INTO session_cleanup_logs VALUES (100, 'active');

-- Execution: Force the page to be all visible before the delete, then delete without pinning VM.
-- Use VACUUM to mark the page all visible, then delete in a transaction that doesn't pin VM.
VACUUM session_cleanup_logs;
BEGIN;
DELETE FROM session_cleanup_logs WHERE session_id = 100;
COMMIT;

-- Teardown
DROP TABLE session_cleanup_logs CASCADE;

-- --- Test Case 2 ---
CREATE TABLE device_registry (dev_code integer, dev_name text); INSERT INTO device_registry VALUES (99, 'router'); DELETE FROM device_registry WHERE dev_code = 99; DROP TABLE device_registry;

-- --- Test Case 3 ---
CREATE TABLE archive_metrics (metric_id integer, metric_val text); INSERT INTO archive_metrics VALUES (50, 'cpu_load'); VACUUM archive_metrics; DELETE FROM archive_metrics WHERE metric_id = 50; DROP TABLE archive_metrics;

-- --- Test Case 4 ---
CREATE TABLE batch_queue (queue_id integer); INSERT INTO batch_queue SELECT generate_series(1001,1010); DELETE FROM batch_queue WHERE queue_id = 1005; DROP TABLE batch_queue;

-- --- Test Case 5 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
CREATE TABLE concurrent_locks_test (tx_id integer primary key, tx_state text);
INSERT INTO concurrent_locks_test VALUES (88, 'pending');
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT tx_id FROM concurrent_locks_test WHERE tx_id = 88 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
\! psql -v ON_ERROR_STOP=1 -Atqc "BEGIN; SELECT tx_id FROM concurrent_locks_test WHERE tx_id = 88 FOR SHARE; SELECT pg_sleep(1.0); COMMIT;" >/dev/null 2>&1 &
SELECT pg_sleep(0.25);
DELETE FROM concurrent_locks_test WHERE tx_id = 88;
DROP TABLE concurrent_locks_test CASCADE;

-- --- Test Case 6 ---
CREATE TABLE standard_deletion_chk (seq_num int);
INSERT INTO standard_deletion_chk VALUES (11),(22),(33);
DELETE FROM standard_deletion_chk WHERE seq_num=22;
DROP TABLE standard_deletion_chk;

