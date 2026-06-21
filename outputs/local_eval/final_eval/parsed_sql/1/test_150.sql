-- ===== Commit 150 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: create partitioned table with dependent objects
DROP TABLE IF EXISTS pt_rowtest CASCADE;
DROP FUNCTION IF EXISTS pt_rowtest_func(pt_rowtest);
DROP TYPE IF EXISTS pt_rowtest_type;

CREATE TABLE pt_rowtest (a int, b text, c float) PARTITION BY RANGE (a);
CREATE TABLE pt_rowtest_p1 PARTITION OF pt_rowtest FOR VALUES FROM (1) TO (100);
CREATE TABLE pt_rowtest_p2 PARTITION OF pt_rowtest FOR VALUES FROM (100) TO (200);
INSERT INTO pt_rowtest VALUES (1, 'hello', 1.0), (50, 'world', 2.0), (100, 'test', 3.0);

-- Create dependent objects that reference partitioned table's rowtype
CREATE FUNCTION pt_rowtest_func(pt_rowtest) RETURNS text AS $$ SELECT $1.b $$ LANGUAGE SQL;

-- This ALTER TYPE should trigger find_composite_type_dependencies for partitioned tables
-- It should fail because pt_rowtest_func depends on the rowtype
ALTER TABLE pt_rowtest ALTER COLUMN b TYPE varchar(100);

-- Cleanup (may not reach here if ALTER fails, which is expected)
DROP FUNCTION IF EXISTS pt_rowtest_func(pt_rowtest);
DROP TABLE IF EXISTS pt_rowtest CASCADE;

-- --- Test Case 2 ---
-- Setup: partitioned table with view referencing its columns
DROP VIEW IF EXISTS pt_view_dep;
DROP TABLE IF EXISTS pt_alt_test CASCADE;

CREATE TABLE pt_alt_test (id int, name text, score numeric) PARTITION BY LIST (id);
CREATE TABLE pt_alt_test_a PARTITION OF pt_alt_test FOR VALUES IN (1, 2, 3);
CREATE TABLE pt_alt_test_b PARTITION OF pt_alt_test FOR VALUES IN (4, 5, 6);
INSERT INTO pt_alt_test VALUES (1, 'alice', 95.5), (4, 'bob', 87.3);

-- Create view that depends on partitioned table columns
CREATE VIEW pt_view_dep AS SELECT id, name, score FROM pt_alt_test WHERE score > 90;

-- Try to alter column type on partitioned table (triggers the check)
ALTER TABLE pt_alt_test ALTER COLUMN score TYPE float8;

-- Cleanup
DROP VIEW IF EXISTS pt_view_dep;
DROP TABLE IF EXISTS pt_alt_test CASCADE;

