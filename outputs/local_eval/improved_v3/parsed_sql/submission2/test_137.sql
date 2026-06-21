-- ===== Commit 137 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a zero-column table and insert a default row
DROP TABLE IF EXISTS zero_col_tab CASCADE;
CREATE TABLE zero_col_tab ();
INSERT INTO zero_col_tab DEFAULT VALUES;

-- Helper function instead of DO block
CREATE OR REPLACE FUNCTION test_runner_137_1() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'SELECT (VALUES (zero_col_tab.*)) FROM zero_col_tab';
    EXCEPTION WHEN OTHERS THEN
        -- We expect a "subquery must return only one column" error
        RAISE NOTICE 'Expected error handled successfully in case 1: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Execution Case 1: Simple scalar subquery with zero-column expansion
SELECT test_runner_137_1();

-- Teardown
DROP FUNCTION test_runner_137_1();

-- --- Test Case 2 ---
-- Helper function instead of DO block
CREATE OR REPLACE FUNCTION test_runner_137_2() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'SELECT * FROM (VALUES (NULL)) v(a) LEFT JOIN zero_col_tab t ON true WHERE (VALUES (t.*)) IS NOT NULL';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error handled successfully in case 2: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Execution Case 2: Join variant with zero-column expansion
SELECT test_runner_137_2();

-- Teardown
DROP FUNCTION test_runner_137_2();
DROP TABLE IF EXISTS zero_col_tab CASCADE;

