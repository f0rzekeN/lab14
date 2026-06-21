-- ===== Commit 139 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_alter_sys CASCADE;
CREATE TABLE test_alter_sys (id INT);
-- Execution: Attempt to alter a system column (id) which has attnum <= 0
ALTER TABLE test_alter_sys ALTER COLUMN id TYPE text;
-- Teardown
DROP TABLE IF EXISTS test_alter_sys CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);
-- Execution: Alter the identity column's type (triggers attidentity check)
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;
-- Teardown
DROP TABLE IF EXISTS test_alter_identity CASCADE;

