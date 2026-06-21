-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Create test table
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

-- Helper function to generate massive amount of subxacts to overflow an 8KB SLRU page
CREATE OR REPLACE FUNCTION generate_massive_subxacts(num_loops integer)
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

-- Execution: 2500 subxacts guarantee spanning across multiple CTs pages (~1024 entries/page)
BEGIN;
SELECT generate_massive_subxacts(2500);
COMMIT;

-- Helper function to safely check commit timestamps if environment allows
CREATE OR REPLACE FUNCTION test_runner_148_check() RETURNS void AS $$
BEGIN
    IF (SELECT setting FROM pg_settings WHERE name = 'track_commit_timestamp') = 'on' THEN
        RAISE NOTICE 'Commit timestamp tracking is enabled, checking xmin data...';
        PERFORM count(pg_xact_commit_timestamp(xmin)) FROM v21_148_stress;
    ELSE
        RAISE NOTICE 'Commit timestamp tracking is NOT enabled by sandbox.';
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Execution
SELECT test_runner_148_check();

-- Cleanup
DROP FUNCTION test_runner_148_check();
DROP FUNCTION generate_massive_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;

-- --- Test Case 2 ---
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
ROLLBACK;

-- Cleanup
DROP TABLE tx_cleanup_test CASCADE;

