-- ===== Commit 137 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE empty_tab (x int);
ALTER TABLE empty_tab DROP COLUMN x;  -- zero columns
INSERT INTO empty_tab DEFAULT VALUES;

-- === Main Test ===: VALUES with zero-column subquery
SELECT * FROM (VALUES ((SELECT * FROM empty_tab))) AS v;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE multi_empty (id int);
ALTER TABLE multi_empty DROP COLUMN id;  -- zero columns
INSERT INTO multi_empty DEFAULT VALUES;
INSERT INTO multi_empty DEFAULT VALUES;

-- === Main Test ===: VALUES with multiple zero-column rows
SELECT * FROM (VALUES ((SELECT * FROM multi_empty LIMIT 1), (SELECT * FROM multi_empty OFFSET 1))) AS v;

-- === Cleanup ===

