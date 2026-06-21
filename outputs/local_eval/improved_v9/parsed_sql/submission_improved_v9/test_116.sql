-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

CREATE OR REPLACE FUNCTION test_runner_116_1() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'CREATE OR REPLACE FUNCTION test_bad_func_normal() RETURNS INT AS $func$
        BEGIN
            RETURN 1
        END;
        $func$ LANGUAGE plpgsql;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected syntax error caught: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

SELECT test_runner_116_1();

DROP FUNCTION test_runner_116_1();
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

