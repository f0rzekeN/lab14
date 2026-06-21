-- ===== Commit 105 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT PRIMARY KEY, val INT GENERATED ALWAYS AS (id * 2) STORED);
CREATE OR REPLACE FUNCTION test_trigger_func() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER test_trigger BEFORE UPDATE ON test_t1 FOR EACH ROW EXECUTE FUNCTION test_trigger_func();
INSERT INTO test_t1 (id) VALUES (1);

-- Execution: UPDATE triggers the trigger, which calls ExecGetExtraUpdatedCols before ExecInitStoredGenerated
UPDATE test_t1 SET id = 2 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT PRIMARY KEY, val INT);
CREATE OR REPLACE FUNCTION test_trigger_func2() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER test_trigger2 BEFORE UPDATE ON test_t2 FOR EACH ROW EXECUTE FUNCTION test_trigger_func2();
INSERT INTO test_t2 (id, val) VALUES (1, 10);

-- Execution: UPDATE triggers the trigger, but no generated columns exist
UPDATE test_t2 SET val = 20 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t2 CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func2 CASCADE;

