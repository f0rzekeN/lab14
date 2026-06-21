-- ===== Commit 105 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_t2 (id INT PRIMARY KEY, val INT);
CREATE OR REPLACE FUNCTION test_trigger_func2() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER test_trigger2 BEFORE UPDATE ON test_t2 FOR EACH ROW EXECUTE FUNCTION test_trigger_func2();
INSERT INTO test_t2 (id, val) VALUES (1, 10);

-- === Main Test ===: UPDATE triggers the trigger, but no generated columns exist
UPDATE test_t2 SET val = 20 WHERE id = 1;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_t3 (id INT PRIMARY KEY, val INT GENERATED ALWAYS AS (id * 2) STORED, extra INT);
CREATE OR REPLACE FUNCTION test_trigger_func3() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER test_trigger3 BEFORE UPDATE ON test_t3 FOR EACH ROW EXECUTE FUNCTION test_trigger_func3();
INSERT INTO test_t3 (id, extra) VALUES (1, 100);

-- === Main Test ===: UPDATE only non-generated column
UPDATE test_t3 SET extra = 200 WHERE id = 1;

-- === Cleanup ===

