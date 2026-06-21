-- ===== Commit 133 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS xid_list_test CASCADE;
CREATE TABLE xid_list_test (id INT PRIMARY KEY, val TEXT);

-- Execution
-- Generate transactions and track current transaction IDs
BEGIN;
INSERT INTO xid_list_test VALUES (1, 'a');
SELECT txid_current();
COMMIT;

BEGIN;
INSERT INTO xid_list_test VALUES (2, 'b');
SELECT txid_current();
COMMIT;

-- Safely attempt to create and execute changes on a logical decoding slot if replication is enabled
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_settings WHERE name = 'wal_level' AND setting = 'logical') THEN
        PERFORM pg_create_logical_replication_slot('test_slot_xid', 'test_decoding');

        INSERT INTO xid_list_test VALUES (3, 'c');

        PERFORM * FROM pg_logical_slot_get_changes('test_slot_xid', NULL, NULL);
        PERFORM pg_drop_replication_slot('test_slot_xid');
    END IF;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS xid_list_test CASCADE;

