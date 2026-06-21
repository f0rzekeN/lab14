-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_commit_ts CASCADE;
CREATE TABLE test_commit_ts (id INT);

-- Execution
-- Execute PL/pgSQL block with multiple nested EXCEPTION blocks to generate subtransactions
DO $$
BEGIN
    INSERT INTO test_commit_ts VALUES (1);
    BEGIN
        INSERT INTO test_commit_ts VALUES (2);
    EXCEPTION WHEN OTHERS THEN
        -- handle/ignore
    END;
    BEGIN
        INSERT INTO test_commit_ts VALUES (3);
    EXCEPTION WHEN OTHERS THEN
        -- handle/ignore
    END;
END;
$$;

-- Safely retrieve commit timestamps if tracking is enabled
SELECT pg_xact_commit_timestamp(xmin::text::xid)
FROM test_commit_ts
WHERE EXISTS (
    SELECT 1 FROM pg_settings WHERE name = 'track_commit_timestamp' AND setting = 'on'
);

-- Teardown
DROP TABLE IF EXISTS test_commit_ts CASCADE;

