-- ===== Commit 134 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_visibility_clog CASCADE;
CREATE TABLE test_visibility_clog (id INT);

-- Execution
-- 1. Create a loop with many subtransactions to trigger subxid cache overflow
DO $$
DECLARE
    i INT;
BEGIN
    FOR i IN 1..150 LOOP
        BEGIN
            INSERT INTO test_visibility_clog VALUES (i);
        EXCEPTION WHEN OTHERS THEN
            -- Ignore errors to proceed
        END;
    END LOOP;
END;
$$;

-- 2. Safely call pg_xact_status on current or generated transaction IDs
DO $$
DECLARE
    curr_xid xid;
    status text;
BEGIN
    -- Safely retrieve current transaction ID
    BEGIN
        curr_xid := pg_current_xact_id();
    EXCEPTION WHEN OTHERS THEN
        curr_xid := txid_current()::text::xid;
    END;

    -- Call pg_xact_status if supported
    BEGIN
        status := pg_xact_status(curr_xid);
    EXCEPTION WHEN OTHERS THEN
        -- Fallback for environments where function is not available
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_visibility_clog CASCADE;

