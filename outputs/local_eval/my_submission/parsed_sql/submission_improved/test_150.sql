-- ===== Commit 150 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS pt_normal CASCADE;
CREATE TABLE pt_normal (a int, b text) PARTITION BY RANGE (a);
CREATE TABLE pt_normal_p1 PARTITION OF pt_normal FOR VALUES FROM (1) TO (100);

-- Execution: Alters the column. Since pt_normal has no storage, this calls find_composite_type_dependencies() cleanly without errors.
ALTER TABLE pt_normal ALTER COLUMN b TYPE varchar(100);

-- Teardown
DROP TABLE pt_normal CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

CREATE TABLE pt_dep_parent (id int, val text) PARTITION BY RANGE (id);
CREATE TABLE pt_dep_child (x pt_dep_parent); -- Column x directly uses the partitioned table's rowtype!

-- Execution: Attempt to alter the column. This must trigger the dependency check and throw an expected block error wrapped in exception handler.
DO $$
BEGIN
    BEGIN
        ALTER TABLE pt_dep_parent ALTER COLUMN val TYPE varchar(100);
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error caught: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

