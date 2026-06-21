-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Initialize data
DROP TABLE IF EXISTS tb_race_sim CASCADE;
CREATE TABLE tb_race_sim (pk INT PRIMARY KEY, payload TEXT);
INSERT INTO tb_race_sim SELECT x, 'base_data' FROM generate_series(1, 80) x;

-- Sequential updates in transaction
BEGIN;
UPDATE tb_race_sim SET payload = 'locked_tuple' WHERE pk = 10;
UPDATE tb_race_sim SET payload = 'trigger_other_buffer' WHERE pk = 5;
COMMIT;

-- Test concurrent-style updates with savepoints
BEGIN;
UPDATE tb_race_sim SET payload = 'save1' WHERE pk = 20;
SAVEPOINT sp1;
UPDATE tb_race_sim SET payload = 'save2' WHERE pk = 20;
ROLLBACK TO sp1;
UPDATE tb_race_sim SET payload = 'final' WHERE pk = 20;
COMMIT;

-- Teardown
DROP TABLE tb_race_sim CASCADE;

-- --- Test Case 2 ---
-- Initialize close-to-full pages
DROP TABLE IF EXISTS tb_fsm_exhaust CASCADE;
CREATE TABLE tb_fsm_exhaust (row_id INT PRIMARY KEY, chunk TEXT);
INSERT INTO tb_fsm_exhaust SELECT x, repeat('A', 1200) FROM generate_series(1, 50) x;

-- Consume space and test free space map
UPDATE tb_fsm_exhaust SET chunk = repeat('B', 2200) WHERE row_id = 1;

-- Execute large update that may require page split
UPDATE tb_fsm_exhaust SET chunk = repeat('C', 3500) WHERE row_id = 2;

-- Check table size and statistics
SELECT pg_size_pretty(pg_total_relation_size('tb_fsm_exhaust'));

-- Teardown
DROP TABLE tb_fsm_exhaust CASCADE;

-- --- Test Case 3 ---
-- Setup stress table with low fillfactor
DROP TABLE IF EXISTS tb_hio_stress CASCADE;
CREATE TABLE tb_hio_stress (key_id int, filler text) WITH (fillfactor=15);
INSERT INTO tb_hio_stress SELECT i, repeat('X', 40) FROM generate_series(1, 300) i;
VACUUM (FREEZE) tb_hio_stress;

-- Perform chaotic updates to exercise free space management
DO $$ BEGIN
    FOR m IN 1..120 LOOP
        UPDATE tb_hio_stress SET filler=repeat('Y', 250) WHERE key_id=((random()*299)::int+1);
    END LOOP;
END $$;

-- Insert additional data to test page allocation
INSERT INTO tb_hio_stress SELECT 800000+(random()*99999)::int, repeat('Z', 180) FROM generate_series(1, 50);

-- Check final statistics
SELECT count(*), pg_size_pretty(pg_total_relation_size('tb_hio_stress')) FROM tb_hio_stress;

DROP TABLE tb_hio_stress CASCADE;

-- --- Test Case 4 ---
-- Setup table for heap allocation testing
DROP TABLE IF EXISTS tb_alloc_test CASCADE;
CREATE TABLE tb_alloc_test (uid int, block text) WITH (fillfactor=70);
INSERT INTO tb_alloc_test SELECT v, repeat('K', 1600) FROM generate_series(1, 20) AS v;
VACUUM (FREEZE) tb_alloc_test;

-- Test HOT (Heap Only Tuple) updates
DO $$
DECLARE
    i INT;
BEGIN
    FOR i IN 1..50 LOOP
        UPDATE tb_alloc_test SET block = repeat('L', 1600) WHERE uid = (i % 20) + 1;
        IF i % 10 = 0 THEN
            ANALYZE tb_alloc_test;
        END IF;
    END LOOP;
END $$;

-- Insert more data to test page splitting
INSERT INTO tb_alloc_test SELECT v + 100, repeat('M', 1600) FROM generate_series(1, 10) AS v;

-- Check statistics
SELECT pg_size_pretty(pg_total_relation_size('tb_alloc_test'));

-- Teardown
DROP TABLE tb_alloc_test CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS lock_pattern_test CASCADE;
CREATE TABLE lock_pattern_test (id INT PRIMARY KEY, data TEXT) WITH (fillfactor=50);
INSERT INTO lock_pattern_test SELECT i, repeat('P', 500) FROM generate_series(1, 100) i;

-- Test 1: Update with FOR UPDATE followed by regular update
BEGIN;
SELECT * FROM lock_pattern_test WHERE id = 1 FOR UPDATE;
UPDATE lock_pattern_test SET data = repeat('Q', 500) WHERE id = 1;
COMMIT;

-- Test 2: Multiple updates in same transaction
BEGIN;
UPDATE lock_pattern_test SET data = repeat('R', 500) WHERE id = 2;
UPDATE lock_pattern_test SET data = repeat('S', 500) WHERE id = 2;
UPDATE lock_pattern_test SET data = repeat('T', 500) WHERE id = 2;
COMMIT;

-- Test 3: Update with savepoint rollback
BEGIN;
UPDATE lock_pattern_test SET data = repeat('U', 500) WHERE id = 3;
SAVEPOINT sp;
UPDATE lock_pattern_test SET data = repeat('V', 500) WHERE id = 3;
ROLLBACK TO sp;
UPDATE lock_pattern_test SET data = repeat('W', 500) WHERE id = 3;
COMMIT;

-- Teardown
DROP TABLE lock_pattern_test CASCADE;

