-- ===== Commit 118 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_t1 CASCADE;
CREATE TABLE test_t1 (id INT);

-- Execution: Attempt to create a non-ON-SELECT rule named "_RETURN" (triggers the patch line)
DO $$
BEGIN
    BEGIN
        EXECUTE 'CREATE RULE "_RETURN" AS ON INSERT TO test_t1 DO INSTEAD NOTHING;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error successfully caught: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;
CREATE TABLE test_t2 (id INT);
CREATE VIEW test_v1 AS SELECT * FROM test_t2;

-- Execution: Attempt to overwrite view's _RETURN rule with non-ON-SELECT rule (triggers the patch line)
DO $$
BEGIN
    BEGIN
        EXECUTE 'CREATE OR REPLACE RULE "_RETURN" AS ON UPDATE TO test_v1 DO INSTEAD NOTHING;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected error successfully caught: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP VIEW IF EXISTS test_v1 CASCADE;
DROP TABLE IF EXISTS test_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP VIEW IF EXISTS test_t3 CASCADE;
DROP TABLE IF EXISTS test_t3 CASCADE;
CREATE TABLE test_t3 (id INT);

-- Execution: This converts test_t3 from a TABLE to a VIEW implicitly
CREATE RULE "_RETURN" AS ON SELECT TO test_t3 DO INSTEAD SELECT * FROM test_t3;

-- Teardown: Must use DROP VIEW because the table is now a view!
DROP VIEW IF EXISTS test_t3 CASCADE;

