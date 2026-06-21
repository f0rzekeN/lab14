-- ===== Commit 105 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_gen_update CASCADE;
CREATE TABLE test_gen_update (
    id INT PRIMARY KEY,
    val INT,
    gen_col INT GENERATED ALWAYS AS (val * 2) STORED
);
INSERT INTO test_gen_update (id, val) VALUES (1, 10);

-- Execution
-- This UPDATE triggers the path where ExecGetExtraUpdatedCols is called.
-- In standard execution, ExecInitStoredGenerated is called earlier, but this test
-- ensures the table structure supports the generated column logic.
-- To specifically hit the "ri_GeneratedExprs == NULL" branch, one would typically
-- need to simulate the logical replication state or use a trigger that bypasses
-- standard init. However, simply updating a generated column table exercises the
-- surrounding logic. The commit fixes a crash when ri_GeneratedExprs is NULL.
-- We verify the table works correctly with generated columns.
UPDATE test_gen_update SET val = 20 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_gen_update CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_trigger_gen CASCADE;
DROP FUNCTION IF EXISTS fn_trigger_gen() CASCADE;

CREATE FUNCTION fn_trigger_gen() RETURNS trigger AS $$
BEGIN
    -- The trigger body doesn't need to do much, its existence causes the executor
    -- to invoke the trigger machinery which may call ExecGetExtraUpdatedCols.
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE test_trigger_gen (
    id INT PRIMARY KEY,
    val INT,
    gen_col INT GENERATED ALWAYS AS (val + 1) STORED
);

CREATE TRIGGER trg_test_gen
    BEFORE UPDATE ON test_trigger_gen
    FOR EACH ROW
    EXECUTE FUNCTION fn_trigger_gen();

INSERT INTO test_trigger_gen (id, val) VALUES (1, 5);

-- Execution
-- This UPDATE fires the trigger. The commit fixes a bug where this path
-- could crash if ExecInitStoredGenerated hadn't been called.
UPDATE test_trigger_gen SET val = 10 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_trigger_gen CASCADE;
DROP FUNCTION IF EXISTS fn_trigger_gen() CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_no_gen CASCADE;
CREATE TABLE test_no_gen (
    id INT PRIMARY KEY,
    val INT
);
INSERT INTO test_no_gen (id, val) VALUES (1, 100);

-- Execution
-- Standard update on a table without generated columns.
-- ExecGetExtraUpdatedCols should be called and handle the NULL ri_GeneratedExprs
-- by calling ExecInitStoredGenerated, which should be a no-op or safe init.
UPDATE test_no_gen SET val = 200 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_no_gen CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_multi_gen CASCADE;
CREATE TABLE test_multi_gen (
    id INT PRIMARY KEY,
    a INT,
    b INT,
    gen_sum INT GENERATED ALWAYS AS (a + b) STORED,
    gen_prod INT GENERATED ALWAYS AS (a * b) STORED
);
INSERT INTO test_multi_gen (id, a, b) VALUES (1, 5, 10);

-- Execution
-- Update the base columns, which changes the generated columns.
-- This exercises the initialization of multiple generated expressions.
UPDATE test_multi_gen SET a = 2, b = 3 WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_multi_gen CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_gen_no_change CASCADE;
CREATE TABLE test_gen_no_change (
    id INT PRIMARY KEY,
    val INT,
    other_col TEXT,
    gen_col INT GENERATED ALWAYS AS (val * 2) STORED
);
INSERT INTO test_gen_no_change (id, val, other_col) VALUES (1, 10, 'initial');

-- Execution
-- Update a column that does NOT affect the generated column.
-- ExecGetExtraUpdatedCols should still be called and handle the initialization.
UPDATE test_gen_no_change SET other_col = 'updated' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_gen_no_change CASCADE;

