-- ===== Commit 147 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE TABLE test_t2_u147_0 (id INT);
INSERT INTO test_t2_u147_0 VALUES (NULL);
CREATE UNIQUE INDEX idx_t2_id ON test_t2_u147_0 (id);

-- Execution (expected to fail due to NULL values, but still reaches the new code path if successful)
ALTER TABLE test_t2_u147_0 ADD PRIMARY KEY USING INDEX idx_t2_id;

-- Teardown

-- --- Test Case 2 ---
-- Setup
CREATE TABLE test_t3_u147_1 (id INT);
CREATE UNIQUE INDEX idx_t3_id ON test_t3_u147_1 (id);

-- Execution
ALTER TABLE test_t3_u147_1 ADD PRIMARY KEY USING INDEX idx_t3_id;

-- Teardown

