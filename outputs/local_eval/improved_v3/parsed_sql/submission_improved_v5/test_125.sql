-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE TABLE session_cleanup_logs (session_id INT PRIMARY KEY, status TEXT);
INSERT INTO session_cleanup_logs VALUES (100, 'active');
VACUUM session_cleanup_logs;
BEGIN;
DELETE FROM session_cleanup_logs WHERE session_id = 100;
COMMIT;
DROP TABLE session_cleanup_logs;

CREATE TABLE device_registry (dev_code integer, dev_name text);
INSERT INTO device_registry VALUES (99, 'router');
DELETE FROM device_registry WHERE dev_code = 99;
DROP TABLE device_registry;

CREATE TABLE archive_metrics (metric_id integer, metric_val text);
INSERT INTO archive_metrics VALUES (50, 'cpu_load');
VACUUM archive_metrics;
DELETE FROM archive_metrics WHERE metric_id = 50;
DROP TABLE archive_metrics;

CREATE TABLE batch_queue (queue_id integer);
INSERT INTO batch_queue SELECT generate_series(1001,1010);
DELETE FROM batch_queue WHERE queue_id = 1005;
DROP TABLE batch_queue;

CREATE TABLE test_xmax_change (id INT PRIMARY KEY, data TEXT);
INSERT INTO test_xmax_change VALUES (1, 'initial');

BEGIN;
DELETE FROM test_xmax_change WHERE id = 1;
ROLLBACK;

VACUUM test_xmax_change;
DELETE FROM test_xmax_change WHERE id = 1;
COMMIT;

DROP TABLE test_xmax_change;

CREATE TABLE vm_variations (id INT PRIMARY KEY, val TEXT);
INSERT INTO vm_variations SELECT i, 'data' FROM generate_series(1, 20) i;

UPDATE vm_variations SET val = 'updated' WHERE id <= 10;
VACUUM vm_variations;
DELETE FROM vm_variations WHERE id IN (5, 15);

DROP TABLE vm_variations;

