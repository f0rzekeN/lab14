-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a table and populate it with rows
DROP TABLE IF EXISTS test_del_vm CASCADE;
CREATE TABLE test_del_vm (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_del_vm SELECT g, 'payload' FROM generate_series(1, 2000) g;

-- Freeze the vacuum state to force all rows and physical pages onto all-visible status
VACUUM (FREEZE, ANALYZE) test_del_vm;

-- Execution: Delete all rows on the frozen all-visible pages to cover heap_delete buffer validation paths
DELETE FROM test_del_vm;

-- Teardown
DROP TABLE IF EXISTS test_del_vm CASCADE;

