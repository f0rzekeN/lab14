-- ===== Commit 128 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create partitioned table and physical partition
DROP TABLE IF EXISTS part_expr_tbl CASCADE;
DROP TABLE IF EXISTS part_expr_sub CASCADE;

CREATE TABLE part_expr_tbl (
    id INT,
    val TEXT
) PARTITION BY RANGE (id);

CREATE TABLE part_expr_sub PARTITION OF part_expr_tbl FOR VALUES FROM (1) TO (100);

-- Create expression-based index containing predicate logic directly on the partition subtable
CREATE INDEX sub_expr_idx ON part_expr_sub (lower(val)) WHERE id > 10;

-- Execution: Create the matching index on the parent. The new code uses BuildIndexInfo to align expressions for comparison
CREATE INDEX parent_expr_idx ON part_expr_tbl (lower(val)) WHERE id > 10;

-- Teardown
DROP TABLE IF EXISTS part_expr_tbl CASCADE;

