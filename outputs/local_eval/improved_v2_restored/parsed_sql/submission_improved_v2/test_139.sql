-- ===== Commit 139 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_alter_normal CASCADE;
CREATE TABLE test_alter_normal (id INT, val text);
ALTER TABLE test_alter_normal ALTER COLUMN val TYPE varchar(100);
DROP TABLE IF EXISTS test_alter_normal CASCADE;

