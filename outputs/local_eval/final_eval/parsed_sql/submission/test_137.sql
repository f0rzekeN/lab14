-- ===== Commit 137 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS empty_table CASCADE;
CREATE TABLE empty_table ();
INSERT INTO empty_table DEFAULT VALUES;

-- Execution
-- Execute lateral join on values containing zero-column references
SELECT * FROM empty_table t, LATERAL (VALUES (t.*)) s;

-- Teardown
DROP TABLE IF EXISTS empty_table CASCADE;

