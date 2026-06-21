-- ===== Commit 105 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Table with a generated column
DROP TABLE IF EXISTS test_gen_trig CASCADE;
CREATE TABLE test_gen_trig (
    id INT,
    val INT,
    gen_col INT GENERATED ALWAYS AS (val * 2) STORED
);

-- Setup: Trigger function
CREATE OR REPLACE FUNCTION dummy_trigger_fn() RETURNS TRIGGER AS $$
BEGIN
    -- Simply return NEW to proceed with the update
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Setup: Bind BEFORE UPDATE trigger
CREATE TRIGGER trig_before_upd
BEFORE UPDATE ON test_gen_trig
FOR EACH ROW
EXECUTE FUNCTION dummy_trigger_fn();

-- Setup: Bind AFTER UPDATE trigger
CREATE TRIGGER trig_after_upd
AFTER UPDATE ON test_gen_trig
FOR EACH ROW
EXECUTE FUNCTION dummy_trigger_fn();

-- Insert baseline data
INSERT INTO test_gen_trig (id, val) VALUES (1, 10);

-- Execution: UPDATE statement will fire the trigger first,
-- forcing ExecGetExtraUpdatedCols to dynamically initialize ri_GeneratedExprs!
UPDATE test_gen_trig SET val = 20 WHERE id = 1;

-- Teardown
DROP TABLE test_gen_trig CASCADE;
DROP FUNCTION dummy_trigger_fn() CASCADE;

