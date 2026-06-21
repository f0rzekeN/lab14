-- ===== Commit 128 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;
CREATE TABLE parent_idx_tbl (id INT, txt TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_idx_tbl_1 PARTITION OF parent_idx_tbl FOR VALUES FROM (1) TO (100);
CREATE TABLE child_idx_tbl_2 PARTITION OF parent_idx_tbl FOR VALUES FROM (100) TO (200);

INSERT INTO parent_idx_tbl VALUES (50, 'Hello'), (150, 'World');

CREATE INDEX child_idx_1 ON child_idx_tbl_1 (lower(txt)) WHERE id > 0;
CREATE INDEX parent_idx ON parent_idx_tbl (lower(txt)) WHERE id > 0;

DROP TABLE IF EXISTS parent_idx_tbl CASCADE;

