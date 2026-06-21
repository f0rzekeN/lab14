-- ===== Commit 136 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP EVENT TRIGGER IF EXISTS test_ddl_trigger;
DROP FUNCTION IF EXISTS log_ddl_op();
DROP OPERATOR CLASS IF EXISTS test_opclass USING btree CASCADE;
DROP OPERATOR IF EXISTS < (test_type_op, test_type_op);
DROP OPERATOR IF EXISTS = (test_type_op, test_type_op);
DROP FUNCTION IF EXISTS test_type_lt(test_type_op, test_type_op);
DROP FUNCTION IF EXISTS test_type_eq(test_type_op, test_type_op);
DROP FUNCTION IF EXISTS test_type_comp(test_type_op, test_type_op);
DROP TYPE IF EXISTS test_type_op CASCADE;

-- Create custom type and supporting structures
CREATE TYPE test_type_op AS (a INT);

CREATE OR REPLACE FUNCTION test_type_comp(test_type_op, test_type_op)
RETURNS INT AS $$
BEGIN
    IF $1.a < $2.a THEN RETURN -1;
    ELSIF $1.a > $2.a THEN RETURN 1;
    ELSE RETURN 0;
    END IF;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

CREATE OR REPLACE FUNCTION test_type_eq(test_type_op, test_type_op)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN $1.a = $2.a;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

CREATE OR REPLACE FUNCTION test_type_lt(test_type_op, test_type_op)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN $1.a < $2.a;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

CREATE OPERATOR = (
    LEFTARG = test_type_op,
    RIGHTARG = test_type_op,
    FUNCTION = test_type_eq
);

CREATE OPERATOR < (
    LEFTARG = test_type_op,
    RIGHTARG = test_type_op,
    FUNCTION = test_type_lt
);

-- Setup event trigger to verify DDL deparse logic
CREATE OR REPLACE FUNCTION log_ddl_op() RETURNS event_trigger AS $$
BEGIN
    -- Event trigger captures DDL commands
END;
$$ LANGUAGE plpgsql;

CREATE EVENT TRIGGER test_ddl_trigger ON ddl_command_end
    EXECUTE FUNCTION log_ddl_op();

-- Execution
-- Create operator class, triggering implicit operator family creation and deparsing
CREATE OPERATOR CLASS test_opclass
    FOR TYPE test_type_op USING btree AS
    OPERATOR 1 < ,
    OPERATOR 3 = ,
    FUNCTION 1 test_type_comp(test_type_op, test_type_op);

-- Teardown
DROP EVENT TRIGGER IF EXISTS test_ddl_trigger;
DROP FUNCTION IF EXISTS log_ddl_op();
DROP OPERATOR CLASS IF EXISTS test_opclass USING btree CASCADE;
DROP OPERATOR IF EXISTS < (test_type_op, test_type_op);
DROP OPERATOR IF EXISTS = (test_type_op, test_type_op);
DROP FUNCTION IF EXISTS test_type_lt(test_type_op, test_type_op);
DROP FUNCTION IF EXISTS test_type_eq(test_type_op, test_type_op);
DROP FUNCTION IF EXISTS test_type_comp(test_type_op, test_type_op);
DROP TYPE IF EXISTS test_type_op CASCADE;

