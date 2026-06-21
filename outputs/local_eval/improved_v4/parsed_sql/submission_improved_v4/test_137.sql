-- ===== Commit 137 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS zero_col_tab CASCADE;
CREATE TABLE zero_col_tab ();
INSERT INTO zero_col_tab DEFAULT VALUES;

CREATE OR REPLACE FUNCTION test_runner_137_1() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'SELECT (VALUES (zero_col_tab.*)) FROM zero_col_tab';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error handled: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

SELECT test_runner_137_1();

DROP FUNCTION test_runner_137_1();
DROP TABLE IF EXISTS zero_col_tab CASCADE;

