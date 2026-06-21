-- ===== Commit 124 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a partitioned table with a matching child partition
DROP TABLE IF EXISTS part_copy_trig CASCADE;
CREATE TABLE part_copy_trig (
    id INT,
    val TEXT
) PARTITION BY RANGE (id);

CREATE TABLE part_copy_trig_1 PARTITION OF part_copy_trig FOR VALUES FROM (1) TO (100);

-- Create a statement-level trigger on the partitioned parent
CREATE OR REPLACE FUNCTION dummy_trigger_func() RETURNS trigger AS $$
BEGIN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER stmt_trigger
AFTER INSERT ON part_copy_trig
FOR EACH STATEMENT EXECUTE FUNCTION dummy_trigger_func();

-- Execution: COPY into the table with triggers, forcing CIM_SINGLE mode and covering the commented code section
COPY part_copy_trig FROM STDIN WITH (FORMAT csv);
1,row_one
2,row_two
\.

-- Teardown
DROP TABLE IF EXISTS part_copy_trig CASCADE;
DROP FUNCTION IF EXISTS dummy_trigger_func() CASCADE;

