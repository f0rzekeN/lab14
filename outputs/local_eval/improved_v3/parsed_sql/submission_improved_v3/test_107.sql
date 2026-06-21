-- ===== Commit 107 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_opt CASCADE;
CREATE TABLE test_opt (id INT, val INT);
INSERT INTO test_opt VALUES (1, 10), (2, 20);

-- Path 1: Trigger pull_up_subqueries_recurse
-- A standard subquery in the FROM clause that the optimizer will pull up
SELECT * FROM (SELECT * FROM test_opt) sub WHERE id = 1;

-- Path 2: Trigger pull_up_sublinks_jointree_recurse
-- A correlated EXISTS sublink that the optimizer will convert to a join tree
SELECT * FROM test_opt t1 WHERE EXISTS (SELECT 1 FROM test_opt t2 WHERE t1.id = t2.id);

-- Path 3: Trigger is_simple_union_all_recurse
-- A UNION ALL subquery in the FROM clause that needs to be flattened
SELECT * FROM (SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt UNION ALL SELECT id FROM test_opt) sub_union;

-- Path 4: Deeply nested subqueries to ensure actual recursion step-in
SELECT * FROM (SELECT * FROM (SELECT * FROM (SELECT * FROM test_opt) s1) s2) s3;

-- Teardown
DROP TABLE IF EXISTS test_opt CASCADE;

