-- ===== Commit 115 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_torn_visible CASCADE;
CREATE TABLE test_torn_visible (id INT PRIMARY KEY, val TEXT);

-- Insert tuples that are eligible to be frozen and flagged as all-visible quickly
INSERT INTO test_torn_visible SELECT g, 'stable_payload' FROM generate_series(1, 1000) g;

-- Execution: Run freeze vacuum to lock active records, forcing pages to turn all-visible and generate WAL visible logs
VACUUM (FREEZE, ANALYZE) test_torn_visible;

-- Perform updates and vacuum again to ensure multiple visibility state changes
UPDATE test_torn_visible SET val = 'updated_payload' WHERE id % 2 = 0;
VACUUM (FREEZE, ANALYZE) test_torn_visible;

-- Teardown
DROP TABLE IF EXISTS test_torn_visible CASCADE;

