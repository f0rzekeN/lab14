-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Check if track_commit_timestamp is enabled
SHOW track_commit_timestamp;

-- Create test table
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

-- Create function to generate subtransactions
CREATE OR REPLACE FUNCTION generate_bulk_subxacts(num_loops integer)
RETURNS void AS $$
DECLARE
    i integer;
BEGIN
    FOR i IN 1..num_loops LOOP
        BEGIN
            INSERT INTO v21_148_stress VALUES (i);
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Execute transaction with subtransactions
BEGIN;
SELECT generate_bulk_subxacts(50);
COMMIT;

-- Verify data
SELECT count(*) FROM v21_148_stress;

-- Check commit timestamps if enabled
DO $$
BEGIN
    IF (SELECT setting FROM pg_settings WHERE name = 'track_commit_timestamp') = 'on' THEN
        RAISE NOTICE 'Commit timestamp tracking is enabled';
        SELECT count(pg_xact_commit_timestamp(xmin)) FROM v21_148_stress;
    ELSE
        RAISE NOTICE 'Commit timestamp tracking is NOT enabled (requires restart)';
    END IF;
END $$;

-- Cleanup
DROP FUNCTION IF EXISTS generate_bulk_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS subx_test CASCADE;
CREATE TABLE subx_test (id INT, level INT);

-- Deeply nested subtransactions
DO $$
DECLARE
    max_level INT := 10;
BEGIN
    FOR outer_loop IN 1..5 LOOP
        BEGIN
            FOR inner_level IN 1..max_level LOOP
                BEGIN
                    INSERT INTO subx_test VALUES (outer_loop * 100 + inner_level, inner_level);
                    IF inner_level % 3 = 0 THEN
                        RAISE EXCEPTION 'Simulated error at level %', inner_level;
                    END IF;
                EXCEPTION WHEN OTHERS THEN
                    -- Continue after exception
                    NULL;
                END;
            END LOOP;
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END $$;

-- Verify results
SELECT count(*), max(level) FROM subx_test;

-- Cleanup
DROP TABLE subx_test CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS tx_cleanup_test CASCADE;
CREATE TABLE tx_cleanup_test (id INT PRIMARY KEY, status TEXT);

-- Test 1: Partial rollback with savepoints
BEGIN;
INSERT INTO tx_cleanup_test VALUES (1, 'inserted');
SAVEPOINT sp1;
UPDATE tx_cleanup_test SET status = 'updated' WHERE id = 1;
SAVEPOINT sp2;
INSERT INTO tx_cleanup_test VALUES (2, 'will_rollback');
ROLLBACK TO sp1;
COMMIT;

-- Test 2: Full rollback
BEGIN;
INSERT INTO tx_cleanup_test VALUES (3, 'rolled_back');
INSERT INTO tx_cleanup_test VALUES (4, 'also_rolled');
ROLLBACK;

-- Verify
SELECT * FROM tx_cleanup_test;
SELECT count(*) FROM tx_cleanup_test;

-- Cleanup
DROP TABLE tx_cleanup_test CASCADE;

