-- ===== Commit 118 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_rule CASCADE;
CREATE TABLE test_rule (id INT);

-- Execution: Defining a non-SELECT (ON INSERT) rule with the view-only name '_RETURN'
-- This action is expected to fail with the specific object definition error
CREATE RULE "_RETURN" AS ON INSERT TO test_rule DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_rule CASCADE;

