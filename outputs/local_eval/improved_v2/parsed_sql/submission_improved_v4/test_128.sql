-- ===== Commit 128 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT, val INT) PARTITION BY RANGE (id);
CREATE TABLE test_t1_p1 PARTITION OF test_t1 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_t1_p2 PARTITION OF test_t1 FOR VALUES FROM (100) TO (200);

-- Insert some data
INSERT INTO test_t1 VALUES (1, 10), (50, 50), (150, 150);

-- Execution: Create a partitioned index with a predicate.
-- This triggers the code path where DefineIndex builds a new IndexInfo via BuildIndexInfo
-- to match against existing child indexes.
CREATE INDEX idx_t1_val ON test_t1 (val) WHERE val > 0;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT, val INT) PARTITION BY RANGE (id);
CREATE TABLE test_t2_p1 PARTITION OF test_t2 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_t2_p2 PARTITION OF test_t2 FOR VALUES FROM (100) TO (200);

-- Insert some data
INSERT INTO test_t2 VALUES (1, 10), (50, 50), (150, 150);

-- Execution: Create a partitioned index on an expression.
-- The fix ensures that expression preprocessing is applied consistently via BuildIndexInfo.
CREATE INDEX idx_t2_expr ON test_t2 ((val + 1)) WHERE val > 0;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT, val INT, status TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_t3_p1 PARTITION OF test_t3 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_t3_p2 PARTITION OF test_t3 FOR VALUES FROM (100) TO (200);

-- Insert some data
INSERT INTO test_t3 VALUES (1, 10, 'active'), (50, 50, 'inactive'), (150, 150, 'active');

-- Execution: Create a partitioned index with a complex predicate.
CREATE INDEX idx_t3_complex ON test_t3 (val) WHERE status = 'active' AND val > 5;

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_t4_p1 PARTITION OF test_t4 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_t4_p2 PARTITION OF test_t4 FOR VALUES FROM (100) TO (200);

-- Insert some data
INSERT INTO test_t4 VALUES (1, 'abc'), (50, 'xyz'), (150, 'def');

-- Execution: Create a partitioned index with a specific collation.
-- The fix extracts opfamily and collation data from the parent index relation.
CREATE INDEX idx_t4_coll ON test_t4 (val COLLATE "C") WHERE val > 'a';

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT, val1 INT, val2 INT) PARTITION BY RANGE (id);
CREATE TABLE test_t5_p1 PARTITION OF test_t5 FOR VALUES FROM (1) TO (100);
CREATE TABLE test_t5_p2 PARTITION OF test_t5 FOR VALUES FROM (100) TO (200);

-- Insert some data
INSERT INTO test_t5 VALUES (1, 10, 20), (50, 50, 60), (150, 150, 160);

-- Execution: Create a partitioned index on multiple columns.
CREATE INDEX idx_t5_multi ON test_t5 (val1, val2) WHERE val1 > 0;

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

