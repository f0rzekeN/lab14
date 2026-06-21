-- ===== Commit 130 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_constr (a INT);
ALTER TABLE test_constr ADD CONSTRAINT chk_a CHECK (a > 0) NOT VALID;

-- === Main Test ===: pg_get_constraintdef triggers constraint serialization including skip_validation=true
SELECT pg_get_constraintdef(con.oid) FROM pg_constraint con
  WHERE conrelid = 'test_constr'::regclass AND contype = 'c';

-- Also validate it to trigger initially_valid=true
ALTER TABLE test_constr VALIDATE CONSTRAINT chk_a;
SELECT pg_get_constraintdef(con.oid) FROM pg_constraint con
  WHERE conrelid = 'test_constr'::regclass AND contype = 'c';

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
SET debug_print_rewritten = on;
CREATE TABLE test_outconstr (a INT, CONSTRAINT chk_out CHECK (a > 0) NOT VALID);
SET debug_print_rewritten = off;

-- Also trigger via pg_get_constraintdef
SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conname = 'chk_out';

-- Validate constraint
ALTER TABLE test_outconstr VALIDATE CONSTRAINT chk_out;

-- === Cleanup ===

