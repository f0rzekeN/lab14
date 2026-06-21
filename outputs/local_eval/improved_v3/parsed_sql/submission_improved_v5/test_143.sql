-- ===== Commit 143 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_part_tbl CASCADE;
CREATE TABLE test_part_tbl (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_part_tbl_p1 PARTITION OF test_part_tbl FOR VALUES FROM (1) TO (100);

CREATE INDEX test_part_tbl_idx ON test_part_tbl (id);
DROP INDEX test_part_tbl_idx;

DROP TABLE IF EXISTS test_part_tbl CASCADE;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS mismatch_table CASCADE;
CREATE TABLE mismatch_table (id INT);

CREATE OR REPLACE FUNCTION test_runner_143_2() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'DROP INDEX mismatch_table;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

SELECT test_runner_143_2();

DROP FUNCTION test_runner_143_2();
DROP TABLE IF EXISTS mismatch_table CASCADE;

