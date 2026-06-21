-- ===== Commit 139 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_alter_normal CASCADE;
CREATE TABLE test_alter_normal (id INT, val text);

-- Execution: Alter a normal user column (attnum > 0)
ALTER TABLE test_alter_normal ALTER COLUMN val TYPE varchar(100);

-- Teardown
DROP TABLE IF EXISTS test_alter_normal CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_alter_identity CASCADE;
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);

-- Execution: Alter the identity column's type
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;

-- Teardown
DROP TABLE IF EXISTS test_alter_identity CASCADE;

