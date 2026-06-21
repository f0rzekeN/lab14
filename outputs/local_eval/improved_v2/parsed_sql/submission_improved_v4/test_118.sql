-- ===== Commit 118 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);

-- Execution
-- This should fail with: non-view rule for "test_t1" must not be named "_RETURN"
CREATE RULE "_RETURN" AS ON INSERT TO test_t1 DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2_base CASCADE;
DROP VIEW IF EXISTS test_t2_view CASCADE;
CREATE TABLE test_t2_base (id INT);
CREATE VIEW test_t2_view AS SELECT * FROM test_t2_base;

-- Execution
-- This should fail with: non-view rule for "test_t2_view" must not be named "_RETURN"
-- Even though it's a view, the rule is ON INSERT, not ON SELECT, so it's forbidden to use the reserved name.
CREATE RULE "_RETURN" AS ON INSERT TO test_t2_view DO INSTEAD NOTHING;

-- Teardown
DROP VIEW IF EXISTS test_t2_view CASCADE;
DROP TABLE IF EXISTS test_t2_base CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);

-- Execution
-- This should fail with: non-view rule for "test_t3" must not be named "_RETURN"
CREATE RULE "_RETURN" AS ON UPDATE TO test_t3 DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_t3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_t4 CASCADE;
CREATE TABLE test_t4 (id INT);

-- Execution
-- This should fail with: non-view rule for "test_t4" must not be named "_RETURN"
CREATE RULE "_RETURN" AS ON DELETE TO test_t4 DO INSTEAD NOTHING;

-- Teardown
DROP TABLE IF EXISTS test_t4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_t5_base CASCADE;
DROP VIEW IF EXISTS test_t5_view CASCADE;
CREATE TABLE test_t5_base (id INT);
CREATE VIEW test_t5_view AS SELECT * FROM test_t5_base;

-- Execution
-- The view already has an implicit _RETURN rule for ON SELECT.
-- Attempting to replace it with an ON INSERT rule using the same name should fail.
CREATE OR REPLACE RULE "_RETURN" AS ON INSERT TO test_t5_view DO INSTEAD NOTHING;

-- Teardown
DROP VIEW IF EXISTS test_t5_view CASCADE;
DROP TABLE IF EXISTS test_t5_base CASCADE;

