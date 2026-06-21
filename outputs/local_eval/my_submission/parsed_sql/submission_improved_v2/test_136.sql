-- ===== Commit 136 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
DROP OPERATOR CLASS IF EXISTS test_opclass3 USING btree CASCADE;

-- Create a custom access method for testing (btree is standard)
-- Use btree as the access method; create an operator class that will implicitly create an operator family
CREATE OPERATOR CLASS test_opclass1 FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- === Cleanup ===
DROP OPERATOR CLASS test_opclass1 USING btree;

-- --- Test Case 2 ---
-- === Initialization ===
CREATE OPERATOR FAMILY test_opfam1 USING btree;
CREATE OPERATOR CLASS test_opclass2 FOR TYPE int4 USING btree FAMILY test_opfam1 AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- === Cleanup ===
DROP OPERATOR CLASS test_opclass2 USING btree;
DROP OPERATOR FAMILY test_opfam1 USING btree;

-- --- Test Case 3 ---
-- === Initialization ===
CREATE OPERATOR FAMILY test_opfam2 USING btree;

-- === Cleanup ===

-- --- Test Case 4 ---
-- === Initialization ===
CREATE OPERATOR CLASS test_opclass3 FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- === Main Test === (should error: operator family already exists)
CREATE OPERATOR CLASS test_opclass3 FOR TYPE int4 USING btree AS
    OPERATOR 1 <,
    OPERATOR 2 <=,
    OPERATOR 3 =,
    OPERATOR 4 >=,
    OPERATOR 5 >,
    FUNCTION 1 btint4cmp(int4, int4);

-- === Cleanup ===

