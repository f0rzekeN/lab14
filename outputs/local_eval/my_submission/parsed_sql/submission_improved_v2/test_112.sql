-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE ROLE test_user2 LOGIN;
SET SESSION AUTHORIZATION test_user2;
CREATE TABLE test_analyze_perm1 (id INT);
INSERT INTO test_analyze_perm1 VALUES (1);
RESET SESSION AUTHORIZATION;
-- === Main Test ===: run ANALYZE as a different user
SET SESSION AUTHORIZATION test_user2;
ANALYZE test_analyze_perm1;
RESET SESSION AUTHORIZATION;
-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE ROLE test_user3 LOGIN;
SET SESSION AUTHORIZATION test_user3;
-- === Main Test ===: attempt VACUUM on a shared system catalog (requires superuser)
VACUUM pg_database;
RESET SESSION AUTHORIZATION;
-- === Cleanup ===

-- --- Test Case 3 ---
-- === Initialization ===
CREATE ROLE test_user4 LOGIN;
SET SESSION AUTHORIZATION test_user4;
-- === Main Test ===: attempt ANALYZE on a system catalog table
ANALYZE pg_class;
RESET SESSION AUTHORIZATION;
-- === Cleanup ===

