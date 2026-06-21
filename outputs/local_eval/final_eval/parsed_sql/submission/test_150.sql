-- ===== Commit 150 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS dep_tab CASCADE;
DROP TABLE IF EXISTS part_tab CASCADE;

-- Create partitioned table and dependent table using its composite type
CREATE TABLE part_tab (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE part_tab_1 PARTITION OF part_tab FOR VALUES FROM (1) TO (10);
CREATE TABLE dep_tab (col part_tab);

-- Execution
-- Attempting to alter column type will trigger ATPrepAlterColumnType on partitioned table relation type check
BEGIN;
ALTER TABLE part_tab ALTER COLUMN val TYPE VARCHAR(100);
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS dep_tab CASCADE;
DROP TABLE IF EXISTS part_tab CASCADE;

