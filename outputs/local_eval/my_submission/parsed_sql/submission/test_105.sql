-- ===== Commit 105 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT PRIMARY KEY, val INT, gen INT GENERATED ALWAYS AS (val * 2) STORED);
CREATE OR REPLACE FUNCTION test_trigger_func() RETURNS TRIGGER AS $$ BEGIN RETURN NEW; END; $$ LANGUAGE plpgsql;

-- Force a column-specific trigger to coerce trigger.c to fetch ExtraUpdatedCols
CREATE TRIGGER test_trigger_1 BEFORE UPDATE OF val ON test_t1 FOR EACH ROW EXECUTE FUNCTION test_trigger_func();
-- Enable replica trigger to probe logical replication behavior
ALTER TABLE test_t1 ENABLE REPLICA TRIGGER test_trigger_1;

INSERT INTO test_t1 (id, val) VALUES (1, 10);

-- Path 1: Standard update
UPDATE test_t1 SET val = 20 WHERE id = 1;

-- Path 2: Upsert path (ON CONFLICT DO UPDATE) to probe alternative initialization flows
INSERT INTO test_t1 (id, val) VALUES (1, 30) ON CONFLICT (id) DO UPDATE SET val = EXCLUDED.val;

-- Path 3: Cursor-based update path
BEGIN;
DECLARE c CURSOR FOR SELECT * FROM test_t1 WHERE id = 1 FOR UPDATE;
FETCH c;
UPDATE test_t1 SET val = 40 WHERE CURRENT OF c;
COMMIT;

-- Path 4: Cross-partition update (Cross-Partition Routing) to trigger dynamic ResultRelInfo creation
DROP TABLE IF EXISTS test_part CASCADE;
CREATE TABLE test_part (id INT, val INT, gen INT GENERATED ALWAYS AS (val * 2) STORED) PARTITION BY LIST (id);
CREATE TABLE test_part_1 PARTITION OF test_part FOR VALUES IN (1);
CREATE TABLE test_part_2 PARTITION OF test_part FOR VALUES IN (2);
CREATE TRIGGER part_trig BEFORE UPDATE OF val ON test_part FOR EACH ROW EXECUTE FUNCTION test_trigger_func();

INSERT INTO test_part (id, val) VALUES (1, 10);
-- Update partition key to move the row from part_1 to part_2
UPDATE test_part SET id = 2, val = 20 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;
DROP TABLE IF EXISTS test_part CASCADE;
DROP FUNCTION IF EXISTS test_trigger_func CASCADE;

