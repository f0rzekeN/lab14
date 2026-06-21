-- ===== Commit 114 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a table and a HASH index (not default btree)
DROP TABLE IF EXISTS hash_split_test CASCADE;
CREATE TABLE hash_split_test (id INT);
CREATE INDEX hash_split_idx ON hash_split_test USING hash (id);

-- Execution: Insert enough rows to massively overflow the initial hash buckets and force splits
INSERT INTO hash_split_test SELECT generate_series(1, 50000);

-- Teardown
DROP TABLE IF EXISTS hash_split_test CASCADE;

