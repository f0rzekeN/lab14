-- ===== Commit 127 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create referenced primary table and partitioned parent table
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS refer_tbl CASCADE;
DROP TABLE IF EXISTS part_to_attach CASCADE;

CREATE TABLE refer_tbl (id INT PRIMARY KEY);
INSERT INTO refer_tbl VALUES (1);

CREATE TABLE parent_tbl (
    id INT,
    ref_id INT
) PARTITION BY RANGE (id);

-- Define foreign key constraint 'conflicting_fk' on the partitioned parent table
ALTER TABLE parent_tbl ADD CONSTRAINT conflicting_fk FOREIGN KEY (ref_id) REFERENCES refer_tbl(id);

-- Create standalone table and deliberately create a name conflict using the same constraint name
CREATE TABLE part_to_attach (
    id INT,
    ref_id INT
);
ALTER TABLE part_to_attach ADD CONSTRAINT conflicting_fk CHECK (ref_id > 0);

-- Execution: Attach the partition. The system detects the name conflict and choose a new constraint name with attributes
ALTER TABLE parent_tbl ATTACH PARTITION part_to_attach FOR VALUES FROM (1) TO (100);

-- Teardown
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS refer_tbl CASCADE;
DROP TABLE IF EXISTS part_to_attach CASCADE;

