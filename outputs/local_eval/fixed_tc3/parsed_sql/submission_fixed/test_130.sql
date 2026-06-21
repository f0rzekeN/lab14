-- ===== Commit 130 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Turn on parse tree debugging. This forces nodeToString() to be called on the raw
-- parse tree, which contains the 'Constraint' node, directly hitting _outConstraint.
SET debug_print_parse = on;

-- Setup: Create a table with a valid check constraint (initially_valid = true)
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;
CREATE TABLE test_outfuncs_chk (a INT, CONSTRAINT chk_valid CHECK (a > 0));

-- Execution: Add a NOT VALID check constraint (skip_validation = true)
-- The parse tree of this utility command will be dumped to the server log.
ALTER TABLE test_outfuncs_chk ADD CONSTRAINT chk_not_valid CHECK (a < 100) NOT VALID;

-- Teardown and reset GUC
SET debug_print_parse = off;
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;

