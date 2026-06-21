-- ===== Commit 114 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_hash_split CASCADE;
CREATE TABLE test_hash_split (id INT, val TEXT);
CREATE INDEX idx_hash_split ON test_hash_split USING hash (val);

-- Execution: Insert substantial volume of records to force hash index page splitting and overflow allocations
INSERT INTO test_hash_split SELECT g, md5(g::text) FROM generate_series(1, 15000) g;
INSERT INTO test_hash_split SELECT g, md5((g * 3)::text) FROM generate_series(1, 15000) g;

-- Clean up and reorganize the hash space to potentially trigger WAL logging for splits
VACUUM ANALYZE test_hash_split;

-- Teardown
DROP TABLE IF EXISTS test_hash_split CASCADE;

