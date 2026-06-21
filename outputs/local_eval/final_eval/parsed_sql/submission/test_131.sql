-- ===== Commit 131 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_spec_insert CASCADE;
CREATE TABLE test_spec_insert (id INT PRIMARY KEY, val TEXT);

-- Execution
-- First insert to set a base row
INSERT INTO test_spec_insert VALUES (1, 'initial');

-- Trigger speculative insertion pre-checks and conflict handling
INSERT INTO test_spec_insert VALUES (1, 'conflict_update')
ON CONFLICT (id) DO UPDATE SET val = EXCLUDED.val;

INSERT INTO test_spec_insert VALUES (1, 'conflict_nothing')
ON CONFLICT (id) DO NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_spec_insert CASCADE;

