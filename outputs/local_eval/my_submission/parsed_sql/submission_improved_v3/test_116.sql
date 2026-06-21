-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a function with an intentional syntax error
CREATE OR REPLACE FUNCTION fn_syntax_err_normal() RETURNS INT LANGUAGE SQL AS $$
  -- Intentional syntax error to trigger match_prosrc_to_query
  SELECT * FROM ;
$$;

-- Teardown: Clean up the broken function
DROP FUNCTION IF EXISTS fn_syntax_err_normal();

-- --- Test Case 2 ---
-- Disable function body validation
SET check_function_bodies = off;

-- Create a function with invalid SQL that won't be validated immediately
CREATE OR REPLACE FUNCTION fn_invalid_deferred(int) RETURNS int LANGUAGE SQL AS $$
  SELECT $1 + * ERROR_HERE;
$$;

-- Attempt to use the function (will trigger validation and error)
DO $$
BEGIN
    BEGIN
        PERFORM fn_invalid_deferred(42);
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected validation error: %', SQLERRM;
    END;
END $$;

-- Re-enable validation and cleanup
SET check_function_bodies = on;
DROP FUNCTION IF EXISTS fn_invalid_deferred(int);

-- --- Test Case 3 ---
-- Setup
CREATE TABLE test_trigger_tgt (id INT, val TEXT);

-- Create a trigger function that references a non-existent function
CREATE OR REPLACE FUNCTION trg_validator_broken() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    -- This will trigger validation error when executed
    PERFORM non_existent_function(NEW.id);
    RETURN NEW;
END;
$$;

-- Attach trigger (will succeed since we're not validating)
CREATE TRIGGER trg_broken BEFORE INSERT ON test_trigger_tgt
    FOR EACH ROW EXECUTE FUNCTION trg_validator_broken();

-- Attempt to insert (will trigger validation error)
DO $$
BEGIN
    BEGIN
        INSERT INTO test_trigger_tgt VALUES (1, 'test');
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error: %', SQLERRM;
    END;
END $$;

-- Teardown
DROP TABLE test_trigger_tgt CASCADE;
DROP FUNCTION IF EXISTS trg_validator_broken();

-- --- Test Case 4 ---
-- Test 1: Missing column reference
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT ';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Parser error caught: %', SQLERRM;
    END;
END $$;

-- Test 2: Invalid operator
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT 1 + ';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Parser error caught: %', SQLERRM;
    END;
END $$;

-- Test 3: Unterminated string
DO $$
BEGIN
    BEGIN
        EXECUTE 'SELECT ''test';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Parser error caught: %', SQLERRM;
    END;
END $$;

