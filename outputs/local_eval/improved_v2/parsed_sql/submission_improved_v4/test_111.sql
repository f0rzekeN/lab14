-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS suite_fallback_111_lock CASCADE;
CREATE TABLE suite_fallback_111_lock (id int PRIMARY KEY, val text);
INSERT INTO suite_fallback_111_lock VALUES (1, 'a');

-- Execution
BEGIN;
SELECT * FROM suite_fallback_111_lock WHERE id = 1 FOR KEY SHARE;
SELECT * FROM suite_fallback_111_lock WHERE id = 1 FOR NO KEY UPDATE;
UPDATE suite_fallback_111_lock SET val = 'b' WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS suite_fallback_111_lock CASCADE;

