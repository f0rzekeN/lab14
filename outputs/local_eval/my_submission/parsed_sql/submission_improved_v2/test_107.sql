-- ===== Commit 107 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_t1_u107_0 (id INT);
INSERT INTO test_t1_u107_0 VALUES (1);

-- === Main Test ===: Use a subquery in FROM that will be pulled up, exercising recursion and interrupt check
SELECT * FROM (SELECT * FROM test_t1_u107_0) AS subq WHERE id = 1;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_t2_u107_1 (a INT, b INT);
INSERT INTO test_t2_u107_1 VALUES (1, 2), (3, 4);

-- === Main Test ===: Use EXISTS with correlated subquery to trigger pull_up_sublinks recursion
SELECT * FROM test_t2_u107_1 t1 WHERE EXISTS (SELECT 1 FROM test_t2_u107_1 t2 WHERE t2.a = t1.a);

-- === Cleanup ===

