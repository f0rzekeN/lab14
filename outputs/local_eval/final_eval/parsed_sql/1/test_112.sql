-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE ROLE test_user1 LOGIN;
SET SESSION AUTHORIZATION test_user1;
CREATE TABLE test_vac_perm1 (id INT);
INSERT INTO test_vac_perm1 VALUES (1);
RESET SESSION AUTHORIZATION;
-- Execution: run VACUUM as a different user (superuser) to trigger permission check on non-owned table
SET SESSION AUTHORIZATION test_user1;
VACUUM test_vac_perm1;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP TABLE IF EXISTS test_vac_perm1 CASCADE;
DROP ROLE IF EXISTS test_user1;

-- --- Test Case 2 ---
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
DROP TABLE IF EXISTS test_analyze_perm1 CASCADE;
DROP ROLE IF EXISTS test_user2;

-- --- Test Case 3 ---
-- Setup
CREATE ROLE test_user3 LOGIN;
SET SESSION AUTHORIZATION test_user3;
-- Execution: attempt VACUUM on a shared system catalog (requires superuser)
VACUUM pg_database;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP ROLE IF EXISTS test_user3;

-- --- Test Case 4 ---
-- Setup
CREATE ROLE test_user4 LOGIN;
SET SESSION AUTHORIZATION test_user4;
-- Execution: attempt ANALYZE on a system catalog table
ANALYZE pg_class;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP ROLE IF EXISTS test_user4;

-- --- Test Case 5 ---
-- Setup
CREATE ROLE test_user5 LOGIN;
CREATE ROLE test_user5b LOGIN;
SET SESSION AUTHORIZATION test_user5;
CREATE TABLE test_vac_analyze_perm (id INT);
INSERT INTO test_vac_analyze_perm VALUES (1);
RESET SESSION AUTHORIZATION;
-- Execution: run VACUUM ANALYZE as a different user
SET SESSION AUTHORIZATION test_user5b;
VACUUM ANALYZE test_vac_analyze_perm;
RESET SESSION AUTHORIZATION;
-- Teardown
DROP TABLE IF EXISTS test_vac_analyze_perm CASCADE;
DROP ROLE IF EXISTS test_user5;
DROP ROLE IF EXISTS test_user5b;

