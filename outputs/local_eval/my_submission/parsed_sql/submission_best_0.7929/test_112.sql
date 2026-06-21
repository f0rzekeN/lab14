-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE ROLE test_user2 LOGIN;
SET SESSION AUTHORIZATION test_user2;
CREATE TABLE test_analyze_perm1 (id INT);
INSERT INTO test_analyze_perm1 VALUES (1);
RESET SESSION AUTHORIZATION;
-- Execution: run ANALYZE as a different user
SET SESSION AUTHORIZATION test_user2;
ANALYZE test_analyze_perm1;
RESET SESSION AUTHORIZATION;
-- Teardown

-- --- Test Case 2 ---
-- Setup
CREATE ROLE test_user3 LOGIN;
SET SESSION AUTHORIZATION test_user3;
-- Execution: attempt VACUUM on a shared system catalog (requires superuser)
VACUUM pg_database;
RESET SESSION AUTHORIZATION;
-- Teardown

-- --- Test Case 3 ---
-- Setup
CREATE ROLE test_user4 LOGIN;
SET SESSION AUTHORIZATION test_user4;
-- Execution: attempt ANALYZE on a system catalog table
ANALYZE pg_class;
RESET SESSION AUTHORIZATION;
-- Teardown

