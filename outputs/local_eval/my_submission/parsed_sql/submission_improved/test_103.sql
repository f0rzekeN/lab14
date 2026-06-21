-- ===== Commit 103 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create partitioned table
DROP TABLE IF EXISTS part_replid CASCADE;
CREATE TABLE part_replid (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE part_replid_p1 PARTITION OF part_replid FOR VALUES FROM (1) TO (100);
CREATE TABLE part_replid_p2 PARTITION OF part_replid FOR VALUES FROM (100) TO (200);

-- Set REPLICA IDENTITY on a partition with an index
CREATE INDEX ON part_replid_p1 (id);
ALTER TABLE part_replid_p1 REPLICA IDENTITY USING INDEX part_replid_p1_id_idx;

-- Execution: Trigger index_set_state_flags by altering the partitioned index
ALTER INDEX part_replid_p1_id_idx ALTER COLUMN 1 SET STATISTICS 100;

-- Teardown
DROP TABLE IF EXISTS part_replid CASCADE;

