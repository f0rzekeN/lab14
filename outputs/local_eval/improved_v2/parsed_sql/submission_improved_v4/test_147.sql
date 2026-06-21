-- ===== Commit 147 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);
INSERT INTO test_t1 VALUES (1), (2), (3);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

-- Execution
ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (a INT, b INT, c TEXT);
INSERT INTO test_t2 VALUES (1, 1, 'a'), (2, 2, 'b');
CREATE UNIQUE INDEX idx_t2_ab ON test_t2 (a, b);

-- Execution
ALTER TABLE test_t2 ADD PRIMARY KEY USING INDEX idx_t2_ab;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT NOT NULL);
INSERT INTO test_t3 VALUES (10), (20);
CREATE UNIQUE INDEX idx_t3_id ON test_t3 (id);

-- Execution
ALTER TABLE test_t3 ADD PRIMARY KEY USING INDEX idx_t3_id;

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT);
CREATE UNIQUE INDEX idx_t4_id ON test_t4 (id);

-- Execution
ALTER TABLE test_t4 ADD PRIMARY KEY USING INDEX idx_t4_id;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT);
INSERT INTO test_t5 VALUES (1), (2);
CREATE UNIQUE INDEX idx_t5_expr ON test_t5 ((id + 0));

-- Execution
ALTER TABLE test_t5 ADD PRIMARY KEY USING INDEX idx_t5_expr;

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

