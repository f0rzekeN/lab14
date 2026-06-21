-- ===== Commit 133 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP PUBLICATION IF EXISTS pub_test_xid_list;
DROP TABLE IF EXISTS test_xid_table CASCADE;

CREATE TABLE test_xid_table (id int, data text);
INSERT INTO test_xid_table VALUES (1, 'test');

-- Create publication to trigger replication slot and sync entry logic
-- The internal code path for RelationSyncEntry->streamed_txns uses XidList
CREATE PUBLICATION pub_test_xid_list FOR TABLE test_xid_table;

-- Execution: Start a transaction and insert to potentially trigger streaming logic
-- Note: Actual streaming depends on subscriber, but the list infrastructure is initialized
BEGIN;
INSERT INTO test_xid_table VALUES (2, 'stream_test');
COMMIT;

-- Teardown
DROP PUBLICATION IF EXISTS pub_test_xid_list;
DROP TABLE IF EXISTS test_xid_table CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP PUBLICATION IF EXISTS pub_test_xid_list2;
DROP TABLE IF EXISTS test_xid_table2 CASCADE;

CREATE TABLE test_xid_table2 (id int);
INSERT INTO test_xid_table2 VALUES (1);

CREATE PUBLICATION pub_test_xid_list2 FOR TABLE test_xid_table2;

-- Execution: Perform operations that might trigger list invariant checks
-- The check_list_invariants function is called in lappend_xid and list_member_xid
-- We rely on the internal usage in replication code paths
SELECT pg_create_logical_replication_slot('test_slot_xid', 'test_decoding');

-- Teardown
SELECT pg_drop_replication_slot('test_slot_xid');
DROP PUBLICATION IF EXISTS pub_test_xid_list2;
DROP TABLE IF EXISTS test_xid_table2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP PUBLICATION IF EXISTS pub_test_empty_xid;
DROP TABLE IF EXISTS test_empty_xid_table CASCADE;

CREATE TABLE test_empty_xid_table (id int);

-- Execution: Create publication without any data or active transactions to test NIL list path
CREATE PUBLICATION pub_test_empty_xid FOR TABLE test_empty_xid_table;

-- Teardown
DROP PUBLICATION IF EXISTS pub_test_empty_xid;
DROP TABLE IF EXISTS test_empty_xid_table CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP PUBLICATION IF EXISTS pub_test_dup_xid;
DROP TABLE IF EXISTS test_dup_xid_table CASCADE;

CREATE TABLE test_dup_xid_table (id int);
INSERT INTO test_dup_xid_table VALUES (1);

CREATE PUBLICATION pub_test_dup_xid FOR TABLE test_dup_xid_table;

-- Execution: Multiple inserts in same transaction to potentially trigger duplicate XID handling
BEGIN;
INSERT INTO test_dup_xid_table VALUES (2);
INSERT INTO test_dup_xid_table VALUES (3);
COMMIT;

-- Teardown
DROP PUBLICATION IF EXISTS pub_test_dup_xid;
DROP TABLE IF EXISTS test_dup_xid_table CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP PUBLICATION IF EXISTS pub_test_err_xid;
DROP TABLE IF EXISTS test_err_xid_table CASCADE;

CREATE TABLE test_err_xid_table (id int);
INSERT INTO test_err_xid_table VALUES (1);

CREATE PUBLICATION pub_test_err_xid FOR TABLE test_err_xid_table;

-- Execution: Attempt to create duplicate slot to trigger error handling paths
SELECT pg_create_logical_replication_slot('test_slot_err', 'test_decoding');
-- This should fail if slot exists, testing error paths in list management
SELECT pg_create_logical_replication_slot('test_slot_err', 'test_decoding');

-- Teardown
SELECT pg_drop_replication_slot('test_slot_err');
DROP PUBLICATION IF EXISTS pub_test_err_xid;
DROP TABLE IF EXISTS test_err_xid_table CASCADE;

