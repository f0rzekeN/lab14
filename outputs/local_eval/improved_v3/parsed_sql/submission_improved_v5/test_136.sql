-- ===== Commit 136 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Thoroughly clean up target artifacts
DROP OPERATOR FAMILY IF EXISTS f0rzekeN_explicit_opf USING hash CASCADE;
DROP OPERATOR CLASS IF EXISTS f0rzekeN_implicit_opc USING hash CASCADE;
DROP OPERATOR FAMILY IF EXISTS f0rzekeN_implicit_opc USING hash CASCADE;

-- Execution 1: Explicitly create an operator family
-- This directly covers the patched return statement in DefineOpFamily
CREATE OPERATOR FAMILY f0rzekeN_explicit_opf USING hash;

-- Execution 2: Implicitly create an operator family via operator class
-- Using 'hash' requires only '=' operator, avoiding '<' and '>' XML parsing crashes.
-- This covers the 'else' branch in DefineOpClass where makeNode(CreateOpFamilyStmt) is called.
CREATE OPERATOR CLASS f0rzekeN_implicit_opc FOR TYPE int4 USING hash AS
    OPERATOR 1 =,
    FUNCTION 1 hashint4(int4);

-- Teardown: Clean up everything created
DROP OPERATOR FAMILY IF EXISTS f0rzekeN_explicit_opf USING hash CASCADE;
DROP OPERATOR CLASS IF EXISTS f0rzekeN_implicit_opc USING hash CASCADE;
DROP OPERATOR FAMILY IF EXISTS f0rzekeN_implicit_opc USING hash CASCADE;

