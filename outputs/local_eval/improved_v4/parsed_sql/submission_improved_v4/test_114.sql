-- ===== Commit 114 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS hash_split_test CASCADE;
CREATE TABLE hash_split_test (id INT);
CREATE INDEX hash_split_idx ON hash_split_test USING hash (id);

INSERT INTO hash_split_test SELECT generate_series(1, 50000);

DROP TABLE IF EXISTS hash_split_test CASCADE;

