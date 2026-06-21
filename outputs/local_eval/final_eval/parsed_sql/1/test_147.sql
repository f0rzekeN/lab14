-- ===== Commit 147 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP INDEX IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

-- Execution
ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
INSERT INTO test_t2 VALUES (NULL);
CREATE UNIQUE INDEX idx_t2_id ON test_t2 (id);

-- Execution (expected to fail due to NULL values, but still reaches the new code path if successful)
ALTER TABLE test_t2 ADD PRIMARY KEY USING INDEX idx_t2_id;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

