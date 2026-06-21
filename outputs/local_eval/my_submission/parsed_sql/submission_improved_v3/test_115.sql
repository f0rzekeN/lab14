-- ===== Commit 115 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create table and generate visibility map changes
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 200) AS g;

-- Generate heap visibility WAL records through VACUUM
CHECKPOINT;
VACUUM (FREEZE) probe_115_visible;

-- Update and vacuum to trigger visibility changes
UPDATE probe_115_visible SET payload = repeat('u', 100) WHERE id <= 50;
VACUUM probe_115_visible;

-- Verify data
SELECT count(*) FROM probe_115_visible;

-- Teardown
DROP TABLE IF EXISTS probe_115_visible CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS vm_test CASCADE;
CREATE TABLE vm_test (id INT, data TEXT);
INSERT INTO vm_test SELECT i, repeat('x', 50) FROM generate_series(1, 100) i;

-- Update some rows to create visibility variation
UPDATE vm_test SET data = repeat('y', 50) WHERE id <= 30;

-- Vacuum to update visibility map
VACUUM ANALYZE vm_test;

-- Check visibility map status
SELECT schemaname, tablename, n_live_tup, n_dead_tup
FROM pg_stat_user_tables
WHERE tablename = 'vm_test';

-- Teardown
DROP TABLE vm_test CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS tx_vis_test CASCADE;
CREATE TABLE tx_vis_test (key INT PRIMARY KEY, val TEXT);

-- Insert and rollback to create dead tuples
BEGIN;
INSERT INTO tx_vis_test VALUES (1, 'dead');
ROLLBACK;

-- Insert successful data
INSERT INTO tx_vis_test VALUES (2, 'live');

-- Vacuum to clean up dead tuples
VACUUM tx_vis_test;

-- Verify only live tuple exists
SELECT * FROM tx_vis_test;

-- Teardown
DROP TABLE tx_vis_test CASCADE;

