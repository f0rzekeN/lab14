-- ===== Commit 149 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_t3_u149_0 (a int, b int);
INSERT INTO test_t3_u149_0 VALUES (1, 2), (3, 4);

-- === Main Test ===: Create a view with a row comparison where only left side uses whole-row Var
CREATE VIEW test_v3 AS
SELECT * FROM test_t3_u149_0 WHERE (test_t3_u149_0, ROW(1,2)) > (ROW(3,4), ROW(5,6));
SELECT pg_get_viewdef('test_v3');

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_t5 (x int, y int);
INSERT INTO test_t5 VALUES (NULL, 2), (3, NULL);

-- === Main Test ===: Create a view with a row comparison involving whole-row Vars and NULLs
CREATE VIEW test_v5 AS
SELECT * FROM test_t5 WHERE (test_t5, ROW(NULL, NULL)) > (ROW(1,2), ROW(3,4));
SELECT pg_get_viewdef('test_v5');

-- === Cleanup ===

