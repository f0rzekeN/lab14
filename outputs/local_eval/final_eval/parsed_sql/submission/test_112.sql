-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_vac_perm CASCADE;
CREATE TABLE test_vac_perm (id INT);
INSERT INTO test_vac_perm VALUES (1);

-- Create a temporary role with no privileges
DROP ROLE IF EXISTS test_vac_user;
CREATE ROLE test_vac_user WITH LOGIN;

-- Switch to the unprivileged role
SET ROLE test_vac_user;

-- Execution
-- Expecting: WARNING: permission denied to vacuum "test_vac_perm", skipping it
VACUUM test_vac_perm;

-- Expecting: WARNING: permission denied to analyze "test_vac_perm", skipping it
ANALYZE test_vac_perm;

-- Teardown
RESET ROLE;
DROP TABLE IF EXISTS test_vac_perm CASCADE;
DROP ROLE IF EXISTS test_vac_user;

