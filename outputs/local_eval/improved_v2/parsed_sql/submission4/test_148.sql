-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE TABLE p148(a int); INSERT INTO p148 VALUES(1); SELECT pg_xact_commit_timestamp(txid_current()::text::xid); DROP TABLE p148;

