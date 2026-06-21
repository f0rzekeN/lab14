-- ===== Commit 139 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_alter_sys (id INT);
-- === Main Test ===: Attempt to alter a system column (id) which has attnum <= 0
ALTER TABLE test_alter_sys ALTER COLUMN id TYPE text;
-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_alter_identity (id INT GENERATED ALWAYS AS IDENTITY);
-- === Main Test ===: Alter the identity column's type (triggers attidentity check)
ALTER TABLE test_alter_identity ALTER COLUMN id TYPE bigint;
-- === Cleanup ===

