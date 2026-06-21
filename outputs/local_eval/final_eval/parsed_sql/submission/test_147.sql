-- ===== Commit 147 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_alter_pk CASCADE;
CREATE TABLE test_alter_pk (id INT NOT NULL, val TEXT);

-- Create unique index first
CREATE UNIQUE INDEX test_alter_pk_idx ON test_alter_pk (id);

-- Execution
-- Execute ALTER TABLE ADD PRIMARY KEY USING INDEX to invoke index_constraint_create with marked_as_primary
ALTER TABLE test_alter_pk ADD PRIMARY KEY USING INDEX test_alter_pk_idx;

-- Teardown
DROP TABLE IF EXISTS test_alter_pk CASCADE;

