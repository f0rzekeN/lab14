-- ===== Commit 117 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS fk_part CASCADE;
DROP TABLE IF EXISTS pk_table CASCADE;
DROP TABLE IF EXISTS part_detached CASCADE;

-- Create Primary Key (PK) table
CREATE TABLE pk_table (id INT PRIMARY KEY);
INSERT INTO pk_table VALUES (1);

-- Create Partitioned Foreign Key (FK) table
CREATE TABLE fk_part (
    id INT,
    pk_id INT
) PARTITION BY RANGE (id);

-- Apply FK constraint on the partitioned parent table referencing the PK table
ALTER TABLE fk_part ADD CONSTRAINT fk_part_pk FOREIGN KEY (pk_id) REFERENCES pk_table(id);

-- Create a standalone matching table to be attached as a partition later
CREATE TABLE part_detached (
    id INT,
    pk_id INT
);
INSERT INTO part_detached VALUES (1, 1);

-- Execution
-- 1. Attach partition (calls CloneFkReferenced and CloneFkReferencing to clone constraints)
ALTER TABLE fk_part ATTACH PARTITION part_detached FOR VALUES FROM (1) TO (10);

-- 2. Detach partition (calls ATExecDetachPartition to manage partition trigger cloning)
ALTER TABLE fk_part DETACH PARTITION part_detached;

-- Teardown
DROP TABLE IF EXISTS fk_part CASCADE;
DROP TABLE IF EXISTS pk_table CASCADE;
DROP TABLE IF EXISTS part_detached CASCADE;

