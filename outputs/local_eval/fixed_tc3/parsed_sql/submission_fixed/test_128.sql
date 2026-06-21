-- ===== Commit 128 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a partitioned table with a text column (to exercise collations)
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;
CREATE TABLE parent_idx_tbl (id INT, txt TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_idx_tbl_1 PARTITION OF parent_idx_tbl FOR VALUES FROM (1) TO (100);
CREATE TABLE child_idx_tbl_2 PARTITION OF parent_idx_tbl FOR VALUES FROM (100) TO (200);

INSERT INTO parent_idx_tbl VALUES (50, 'Hello'), (150, 'World');

-- Execution Phase 1: Create an index on the child partition FIRST.
-- We use an expression (lower) and a predicate (WHERE id > 0) to specifically
-- exercise the "expression preprocessing" mentioned in the commit message.
CREATE INDEX child_idx_1 ON child_idx_tbl_1 (lower(txt)) WHERE id > 0;

-- Execution Phase 2: Create the matching index on the parent.
-- This forces DefineIndex to iterate partitions, open the parent index,
-- call BuildIndexInfo on it (which preprocesses the lower() and id>0),
-- and finally pass parentIndex->rd_indcollation/rd_opfamily to CompareIndexInfo.
CREATE INDEX parent_idx ON parent_idx_tbl (lower(txt)) WHERE id > 0;

-- Teardown
DROP TABLE IF EXISTS parent_idx_tbl CASCADE;

