-- ===== Commit 128 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===: partitioned table with text columns requiring collation

CREATE TABLE coll_part (
    id int,
    name text COLLATE "C",
    description text COLLATE "default"
) PARTITION BY RANGE (id);

CREATE TABLE coll_part_p1 PARTITION OF coll_part FOR VALUES FROM (1) TO (100);
CREATE TABLE coll_part_p2 PARTITION OF coll_part FOR VALUES FROM (100) TO (200);
CREATE TABLE coll_part_p3 PARTITION OF coll_part FOR VALUES FROM (200) TO (300);

-- Insert data
INSERT INTO coll_part SELECT g, 'name_' || g, 'desc_' || g FROM generate_series(1, 250) g;

-- Create partitioned index with explicit collation (triggers rd_indcollation matching)
CREATE INDEX coll_part_name_idx ON coll_part(name COLLATE "C");
CREATE INDEX coll_part_desc_idx ON coll_part(description);

-- Create multicolumn index with mixed collations
CREATE INDEX coll_part_multi_idx ON coll_part(name, description);

-- Force index scans to verify indexes work
SET enable_seqscan = off;
SELECT * FROM coll_part WHERE name = 'name_50';
SELECT * FROM coll_part WHERE description = 'desc_150';
SET enable_seqscan = on;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===

CREATE TABLE expr_part (
    id int,
    data text
) PARTITION BY LIST (id);

CREATE TABLE expr_part_a PARTITION OF expr_part FOR VALUES IN (1, 2, 3);
CREATE TABLE expr_part_b PARTITION OF expr_part FOR VALUES IN (4, 5, 6);

INSERT INTO expr_part SELECT (g % 6) + 1, 'data_' || g FROM generate_series(1, 60) g;

-- Expression index on partitioned table (exercises collation matching for expressions)
CREATE INDEX expr_part_lower_idx ON expr_part(lower(data));
CREATE INDEX expr_part_substr_idx ON expr_part(substring(data, 1, 5));

-- Partial index on partitioned table
CREATE INDEX expr_part_partial_idx ON expr_part(id) WHERE id > 3;

SET enable_seqscan = off;
SELECT * FROM expr_part WHERE lower(data) = 'data_10';
SET enable_seqscan = on;

-- === Cleanup ===

