-- ===== Commit 121 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create partitioned table with a primary key and self-referencing constraint
DROP TABLE IF EXISTS part_self_ref CASCADE;
DROP TABLE IF EXISTS part_self_ref_1 CASCADE;

CREATE TABLE part_self_ref (
    id INT PRIMARY KEY,
    parent_id INT,
    val TEXT
) PARTITION BY RANGE (id);

-- Create a self-referencing foreign key constraint on the partition parent table
ALTER TABLE part_self_ref ADD CONSTRAINT fk_self_ref
FOREIGN KEY (parent_id) REFERENCES part_self_ref(id);

-- Create a standalone partition table having its own equivalent primary key
CREATE TABLE part_self_ref_1 (
    id INT PRIMARY KEY,
    parent_id INT,
    val TEXT
);

-- Execution: Attach the partition to trigger CloneFkReferenced and CloneFkReferencing constraint cloning
ALTER TABLE part_self_ref ATTACH PARTITION part_self_ref_1 FOR VALUES FROM (1) TO (100);

-- Teardown
DROP TABLE IF EXISTS part_self_ref CASCADE;

