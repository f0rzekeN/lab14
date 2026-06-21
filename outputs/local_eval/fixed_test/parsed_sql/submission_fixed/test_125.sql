-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Initialize baseline environment
DROP TABLE IF EXISTS tb_basic_deletions CASCADE;
CREATE TABLE tb_basic_deletions (row_id INT, payload TEXT);
INSERT INTO tb_basic_deletions SELECT g, 'dummy_data_' || g FROM generate_series(50, 60) g;

-- Action 1: Delete a normal live tuple (hits the Assert(ItemIdIsNormal) and new init location)
DELETE FROM tb_basic_deletions WHERE row_id = 55;

-- Action 2: Force the page to become all-visible by vacuuming it
VACUUM tb_basic_deletions;

-- Action 3: Delete from the all-visible page to evaluate the short-circuit condition
DELETE FROM tb_basic_deletions WHERE row_id = 52;

-- Cleanup
DROP TABLE tb_basic_deletions CASCADE;

-- --- Test Case 2 ---
-- Setup target table for concurrent access
DROP TABLE IF EXISTS tb_vm_race_target CASCADE;
CREATE TABLE tb_vm_race_target (key_id INT PRIMARY KEY, info TEXT);
INSERT INTO tb_vm_race_target VALUES (888, 'target_tuple_for_deletion');

-- Spawn two background sessions that acquire FOR KEY SHARE locks.
-- This forces PostgreSQL to create a MultiXact lock on the tuple.
\! bash -c 'for i in 1 2; do psql -X -q -c "BEGIN; SELECT info FROM tb_vm_race_target WHERE key_id = 888 FOR KEY SHARE; SELECT pg_sleep(1.5); COMMIT;" > /dev/null 2>&1 & done'

-- Give background workers sufficient time to fully acquire their shared locks
SELECT pg_sleep(0.4);

-- Execute the foreground DELETE.
-- It will hit HeapTupleSatisfiesUpdate returning TM_BeingModified, wait for the
-- background transactions to commit, and then execute the 'goto l1;' path.
-- This explicitly exercises the newly patched IF condition.
DELETE FROM tb_vm_race_target WHERE key_id = 888;

-- Cleanup
DROP TABLE tb_vm_race_target CASCADE;

