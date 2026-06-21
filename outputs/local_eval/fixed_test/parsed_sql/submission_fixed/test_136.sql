-- ===== Commit 136 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup / Teardown (Pre-cleanup)
DROP OPERATOR CLASS IF EXISTS test_opclass_implicit USING btree CASCADE;
DROP OPERATOR FAMILY IF EXISTS test_opfam_explicit USING btree CASCADE;

-- Execution 1: Explicitly create Operator Family.
-- This hits DefineOpFamily -> modified CreateOpFamily call.
CREATE OPERATOR FAMILY test_opfam_explicit USING btree;

-- Execution 2: Implicitly create Operator Family via Operator Class.
-- By omitting the 'FAMILY' clause, DefineOpClass will dynamically allocate a CreateOpFamilyStmt
-- and pass it to CreateOpFamily. This hits the core bug fix.
CREATE OPERATOR CLASS test_opclass_implicit FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- Teardown: Clean up both to keep the database pristine.
DROP OPERATOR CLASS test_opclass_implicit USING btree CASCADE;
DROP OPERATOR FAMILY test_opfam_explicit USING btree CASCADE;

