-- ===== Commit 142 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT, val TEXT);
INSERT INTO test_t1 VALUES (1, 'hello');

-- Execution
-- This calls the new pg_get_querydef(Query*, bool) C function via the SQL wrapper
SELECT pg_get_querydef(querytree, true)
FROM (
    SELECT querytree
    FROM pg_plancache
    WHERE query = 'SELECT * FROM test_t1 WHERE id = 1'
    LIMIT 1
) sub;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
INSERT INTO test_t2 VALUES (1);

-- Execution
SELECT pg_get_querydef(querytree, false)
FROM (
    SELECT querytree
    FROM pg_plancache
    WHERE query = 'SELECT * FROM test_t2'
    LIMIT 1
) sub;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3_base CASCADE;
DROP VIEW IF EXISTS test_t3_view CASCADE;
CREATE TABLE test_t3_base (id INT, data TEXT);
INSERT INTO test_t3_base VALUES (1, 'test');
CREATE VIEW test_t3_view AS SELECT * FROM test_t3_base WHERE id = 1;

-- Execution
-- pg_get_viewdef internally uses ruleutils functions which call get_from_clause_item
-- The view's underlying query has an RTE_SUBQUERY (or similar structure depending on version/optimization)
-- that should now correctly handle alias insertion logic.
SELECT pg_get_viewdef('test_t3_view'::regclass, true);

-- Teardown
DROP VIEW IF EXISTS test_t3_view CASCADE;
DROP TABLE IF EXISTS test_t3_base CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT, name TEXT);
INSERT INTO test_t4 VALUES (1, 'test');
CREATE INDEX idx_t4 ON test_t4 (id);

-- Execution
-- This exercises the refactored GET_PRETTY_FLAGS call in pg_get_indexdef_ext
SELECT pg_get_indexdef(indexrelid, 0, true)
FROM pg_index
WHERE indexrelid = 'idx_t4'::regclass;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5 CASCADE;
CREATE TABLE test_t5 (id INT);
CREATE OR REPLACE FUNCTION test_t5_func() RETURNS trigger AS $$
BEGIN
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_t5 BEFORE INSERT ON test_t5 FOR EACH ROW EXECUTE FUNCTION test_t5_func();

-- Execution
-- This exercises the refactored GET_PRETTY_FLAGS call in pg_get_triggerdef_worker
SELECT pg_get_triggerdef(oid, true)
FROM pg_trigger
WHERE tgname = 'trg_t5';

-- Teardown
DROP TABLE IF EXISTS test_t5 CASCADE;

