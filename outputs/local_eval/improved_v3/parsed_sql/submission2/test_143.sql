-- ===== Commit 143 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create partitioned table and partition
DROP TABLE IF EXISTS test_part_tbl CASCADE;
CREATE TABLE test_part_tbl (id INT, val TEXT) PARTITION BY RANGE (id);
CREATE TABLE test_part_tbl_p1 PARTITION OF test_part_tbl FOR VALUES FROM (1) TO (100);

-- Create partitioned index (automatically propagates to child partition)
CREATE INDEX test_part_tbl_idx ON test_part_tbl (id);

-- Execution: Drop the partitioned index
-- This will call RangeVarCallbackForDropRelation, populating state->actual_relkind,
-- and then invoke find_all_inheritors on the parent table heap.
DROP INDEX test_part_tbl_idx;

-- Teardown
DROP TABLE IF EXISTS test_part_tbl CASCADE;

-- --- Test Case 2 ---
-- Setup: Create a regular table
DROP TABLE IF EXISTS mismatch_table CASCADE;
CREATE TABLE mismatch_table (id INT);

-- Helper function instead of DO block
CREATE OR REPLACE FUNCTION test_runner_143_2() RETURNS void AS $$
BEGIN
    BEGIN
        EXECUTE 'DROP INDEX mismatch_table;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error handled successfully: %', SQLERRM;
    END;
END;
$$ LANGUAGE plpgsql;

-- Execution: Attempt to drop table as an index
SELECT test_runner_143_2();

-- Teardown
DROP FUNCTION test_runner_143_2();
DROP TABLE IF EXISTS mismatch_table CASCADE;

