-- ===== Commit 130 =====
-- Source:  - 

-- --- Test Case 1 ---
SET debug_print_parse = on;

DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;
CREATE TABLE test_outfuncs_chk (a INT, CONSTRAINT chk_valid CHECK (a > 0));

ALTER TABLE test_outfuncs_chk ADD CONSTRAINT chk_not_valid CHECK (a < 100) NOT VALID;

SET debug_print_parse = off;
DROP TABLE IF EXISTS test_outfuncs_chk CASCADE;

