-- ===== Commit 130 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Set message verbosity and turn on parse logs to trigger node serialization through outfuncs.c
DROP TABLE IF EXISTS test_out_constr CASCADE;
SET client_min_messages = log;
SET debug_print_parse = on;

-- Execution: Create a table with a CHECK constraint flagged NOT VALID (initially_valid = false)
-- This serializes the Constraint node through _outConstraint(), outputting the newly supported boolean fields
CREATE TABLE test_out_constr (
    id INT,
    CONSTRAINT chk_positive CHECK (id > 0) NOT VALID
);

-- Teardown
RESET debug_print_parse;
RESET client_min_messages;
DROP TABLE IF EXISTS test_out_constr CASCADE;

