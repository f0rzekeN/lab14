-- ===== Commit 147 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT NOT NULL);
CREATE UNIQUE INDEX idx_t1_id ON test_t1 (id);

-- Directly triggers marked_as_primary -> CacheInvalidateRelcache without column-level NOT NULL alteration
ALTER TABLE test_t1 ADD PRIMARY KEY USING INDEX idx_t1_id;

DROP TABLE test_t1 CASCADE;

