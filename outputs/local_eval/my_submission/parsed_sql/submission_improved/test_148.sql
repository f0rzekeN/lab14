-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
-- 1. Setup Environment and Enable track_commit_timestamp via Safe Restart
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
SHOW data_directory \gset
\setenv PGDATA :data_directory
ALTER SYSTEM SET track_commit_timestamp = on;
ALTER SYSTEM SET port = :'PORT';
ALTER SYSTEM SET unix_socket_directories = :'HOST';

-- 2. Gracefully restart to apply settings
\! pg_ctl restart -D "$PGDATA" -w
\connect :DBNAME
SHOW track_commit_timestamp;

-- 3. Create test table and helper function to generate subtransactions
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

-- This PL/pgSQL function implicitly creates an independent subtransaction for each iteration
CREATE OR REPLACE FUNCTION generate_bulk_subxacts(num_loops integer)
RETURNS void AS $$
DECLARE
    i integer;
BEGIN
    FOR i IN 1..num_loops LOOP
        BEGIN
            -- INSERT forces assignment of a SubXID
            INSERT INTO v21_148_stress VALUES (i);
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 4. Execute a single main transaction containing 100 committed subtransactions
BEGIN;
SELECT generate_bulk_subxacts(100);
COMMIT;

-- 5. Verify the existence and accuracy of the written commit timestamps
SELECT count(pg_xact_commit_timestamp(xmin)) FROM v21_148_stress;

-- 6. Cleanup objects safely
DROP FUNCTION IF EXISTS generate_bulk_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;
ALTER SYSTEM RESET track_commit_timestamp;
ALTER SYSTEM RESET port;
ALTER SYSTEM RESET unix_socket_directories;

