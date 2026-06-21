-- ===== Commit 143 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS parent_table CASCADE;
CREATE TABLE parent_table (id INT, data TEXT) PARTITION BY RANGE (id);
CREATE TABLE child_table PARTITION OF parent_table FOR VALUES FROM (1) TO (100);
CREATE INDEX idx_parent ON parent_table (id);
-- Execution: Attempt concurrent drop (should fail)
DROP INDEX CONCURRENTLY idx_parent;
-- Teardown
DROP TABLE IF EXISTS parent_table CASCADE;

-- --- Test Case 2 ---
-- Setup
CREATE TABLE test_table (id INT, data TEXT);
CREATE INDEX idx_test ON test_table (id);
-- Execution: Drop the plain index
-- Teardown

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS parent_table CASCADE;
CREATE TABLE parent_table (id INT, data TEXT) PARTITION BY RANGE (id);
CREATE TABLE child1 PARTITION OF parent_table FOR VALUES FROM (1) TO (50);
CREATE TABLE child2 PARTITION OF parent_table FOR VALUES FROM (50) TO (100);
CREATE INDEX idx_parent ON parent_table (id);
-- Execution: Drop the partitioned index
DROP INDEX idx_parent;
-- Teardown
DROP TABLE IF EXISTS parent_table CASCADE;

-- --- Test Case 4 ---
DROP VIEW IF EXISTS v143_wrongtype CASCADE;
CREATE VIEW v143_wrongtype AS SELECT 1 AS x;
DROP TABLE v143_wrongtype;
DROP VIEW IF EXISTS v143_wrongtype CASCADE;

