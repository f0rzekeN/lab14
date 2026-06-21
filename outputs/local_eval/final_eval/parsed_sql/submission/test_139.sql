-- ===== Commit 139 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_sys_attr CASCADE;
CREATE TABLE test_sys_attr (id INT);

-- Execution
-- Attempting to alter a system attribute will trigger the transformation check on negative attnum
BEGIN;
ALTER TABLE test_sys_attr ALTER COLUMN ctid SET DATA TYPE text;
ROLLBACK;

BEGIN;
ALTER TABLE test_sys_attr ALTER COLUMN xmin SET DATA TYPE text;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS test_sys_attr CASCADE;

