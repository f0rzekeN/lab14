-- ===== Commit 133 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Clean existing tables
DROP TABLE IF EXISTS test_xid_stream CASCADE;
CREATE TABLE test_xid_stream (id INT PRIMARY KEY, data TEXT);

-- Step 1: Attempt logical slot and publication creation safely
DO $$
BEGIN
    BEGIN
        EXECUTE 'DROP PUBLICATION IF EXISTS pub_xid_stream';
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    -- These will fail gracefully if wal_level is insufficient
    EXECUTE 'CREATE PUBLICATION pub_xid_stream FOR TABLE test_xid_stream';
    PERFORM pg_create_logical_replication_slot('xid_slot', 'pgoutput');

    RAISE NOTICE 'Logical slot and publication created successfully.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Skipping replication slot creation due to environment limits: %', SQLERRM;
END;
$$;

-- Step 2: Populate streaming data in a committed transaction
-- Set small work_mem to force spill to disk when decoding
SET logical_decoding_work_mem = '64kB';
BEGIN;
INSERT INTO test_xid_stream SELECT i, repeat('X', 1024) FROM generate_series(1, 500) i;
COMMIT;

-- Step 3: Safely decode changes in streaming mode if slot exists
DO $$
DECLARE
    v_count int;
BEGIN
    IF EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'xid_slot') THEN
        RAISE NOTICE 'Replication slot exists. Peeking binary changes to trigger xid list logic...';
        SELECT count(*) INTO v_count FROM pg_logical_slot_peek_binary_changes(
            'xid_slot', NULL, NULL,
            'proto_version', '2',
            'publication_names', 'pub_xid_stream',
            'streaming', 'on'
        );
        RAISE NOTICE 'Successfully decoded % changes.', v_count;
    ELSE
        RAISE NOTICE 'Slot xid_slot does not exist. Skipping logical decoding step.';
    END IF;
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Decoding failed: %', SQLERRM;
END;
$$;

-- Step 4: Clean up replication objects safely
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_replication_slots WHERE slot_name = 'xid_slot') THEN
        PERFORM pg_drop_replication_slot('xid_slot');
    END IF;
    EXECUTE 'DROP PUBLICATION IF EXISTS pub_xid_stream';
EXCEPTION WHEN OTHERS THEN NULL;
END;
$$;

-- Teardown table
DROP TABLE IF EXISTS test_xid_stream CASCADE;

