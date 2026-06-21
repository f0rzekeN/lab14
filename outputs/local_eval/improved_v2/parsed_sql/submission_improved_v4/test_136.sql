-- ===== Commit 136 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
-- No specific table needed for operator family creation, but we need a superuser context.
-- We will use a simple btree family for testing.

-- Execution
CREATE OPERATOR FAMILY test_opfamily1 USING btree;

-- Teardown
DROP OPERATOR FAMILY IF EXISTS test_opfamily1 USING btree;

-- --- Test Case 2 ---
-- Setup
-- Create a dummy operator to attach to the class
CREATE OR REPLACE FUNCTION test_int_cmp(int, int) RETURNS int AS $$ SELECT $1 - $2; $$ LANGUAGE sql IMMUTABLE;
CREATE OPERATOR <<test_op (LEFTARG = int, RIGHTARG = int, PROCEDURE = test_int_cmp);

-- Execution
-- This should trigger the implicit family creation path
CREATE OPERATOR CLASS test_opclass1 DEFAULT FOR TYPE int USING btree AS
    OPERATOR 1 <<test_op;

-- Teardown
DROP OPERATOR CLASS IF EXISTS test_opclass1 USING btree;
DROP OPERATOR IF EXISTS <<test_op(int, int);
DROP FUNCTION IF EXISTS test_int_cmp(int, int);

-- --- Test Case 3 ---
-- Setup
CREATE OPERATOR FAMILY test_opfamily3 USING btree;

-- Execution
-- This should fail with a duplicate object error
-- Attempt to create duplicate. psql continues after this expected duplicate_object error.
CREATE OPERATOR FAMILY test_opfamily3 USING btree;

-- Teardown
DROP OPERATOR FAMILY IF EXISTS test_opfamily3 USING btree;

-- --- Test Case 4 ---
-- Setup
CREATE OR REPLACE FUNCTION test_int_cmp2(int, int) RETURNS int AS $$ SELECT $1 - $2; $$ LANGUAGE sql IMMUTABLE;
CREATE OPERATOR <<test_op2 (LEFTARG = int, RIGHTARG = int, PROCEDURE = test_int_cmp2);

-- Execution
CREATE OPERATOR CLASS test_opclass4 FOR TYPE int USING btree AS
    OPERATOR 1 <<test_op2;

-- Teardown
DROP OPERATOR CLASS IF EXISTS test_opclass4 USING btree;
DROP OPERATOR IF EXISTS <<test_op2(int, int);
DROP FUNCTION IF EXISTS test_int_cmp2(int, int);

-- --- Test Case 5 ---
-- Setup
CREATE SCHEMA IF NOT EXISTS test_schema5;

-- Execution
CREATE OPERATOR FAMILY test_schema5.test_opfamily5 USING btree;

-- Teardown
DROP OPERATOR FAMILY IF EXISTS test_schema5.test_opfamily5 USING btree;
DROP SCHEMA IF EXISTS test_schema5 CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP OPERATOR CLASS IF EXISTS suite_commands_catalog_opclass USING btree CASCADE;
DROP TABLE IF EXISTS suite_commands_catalog_tbl CASCADE;
DROP ROLE IF EXISTS suite_commands_catalog_user;

CREATE ROLE suite_commands_catalog_user LOGIN;
CREATE TABLE suite_commands_catalog_tbl (id INT);

-- Create operator class without FAMILY; this will implicitly create an operator family,
-- hitting the code that builds a CreateOpFamilyStmt node (commit 136).
CREATE OPERATOR CLASS suite_commands_catalog_opclass FOR TYPE int4 USING btree AS
  OPERATOR 1 <,
  OPERATOR 2 <=,
  OPERATOR 3 =,
  OPERATOR 4 >=,
  OPERATOR 5 >,
  FUNCTION 1 btint4cmp(int4,int4);

-- Execution: operator-class creation above is the target for this commit.

-- Teardown
DROP OPERATOR CLASS IF EXISTS suite_commands_catalog_opclass USING btree CASCADE;
DROP TABLE IF EXISTS suite_commands_catalog_tbl CASCADE;
DROP ROLE IF EXISTS suite_commands_catalog_user;

-- --- Test Case 7 ---
-- Setup: create table with primary key (creates index and constraint)
DROP TABLE IF EXISTS suite_commands_catalog_fktable CASCADE;
CREATE TABLE suite_commands_catalog_fktable (id INT PRIMARY KEY);

-- Tamper pg_constraint to change the primary key constraint type to foreign key,
-- so the index is now associated with a constraint that is not index-backed.
UPDATE pg_catalog.pg_constraint
   SET contype = 'f'
 WHERE conname = 'suite_commands_catalog_fktable_pkey';

-- Execution: dropping the index will call get_relation_idx_constraint_oid,
-- which must iterate over constraints and skip the one with contype='f',
-- hitting the continue branch added by commit 121.
DROP INDEX suite_commands_catalog_fktable_pkey;

-- Teardown: drop the table cascade removes any remaining constraint debris.
DROP TABLE IF EXISTS suite_commands_catalog_fktable CASCADE;

