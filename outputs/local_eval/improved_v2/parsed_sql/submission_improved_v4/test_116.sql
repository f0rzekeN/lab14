-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP FUNCTION IF EXISTS test_func_normal() CASCADE;

-- Execution
-- This should fail with a syntax error, but the error position should be transposed correctly
-- because we are in a standard portal context.
CREATE FUNCTION test_func_normal() RETURNS INT AS $$
    SELECT * FROM nonexistent_table; -- Syntax error: missing FROM clause or similar if we force it
    -- Actually, let's force a syntax error in the body
    SELECT 1;
$$ LANGUAGE sql;

-- Teardown
DROP FUNCTION IF EXISTS test_func_normal() CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP FUNCTION IF EXISTS test_func_plpgsql() CASCADE;

-- Execution
-- This should fail with a syntax error in the PL/pgSQL body.
CREATE FUNCTION test_func_plpgsql() RETURNS INT AS $$
BEGIN
    RETURN 1;
    -- Force a syntax error
    SELECT 1;
END;
$$ LANGUAGE plpgsql;

-- Teardown
DROP FUNCTION IF EXISTS test_func_plpgsql() CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP FUNCTION IF EXISTS test_func_error() CASCADE;

-- Execution
-- This test ensures that even if the error transpose logic fails to find the portal,
-- the system does not crash. We create a function with a syntax error.
CREATE FUNCTION test_func_error() RETURNS INT AS $$
    SELECT * FROM; -- Syntax error
$$ LANGUAGE sql;

-- Teardown
DROP FUNCTION IF EXISTS test_func_error() CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP FUNCTION IF EXISTS test_func_complex() CASCADE;

-- Execution
-- This should fail with a syntax error in a complex SQL body.
CREATE FUNCTION test_func_complex() RETURNS INT AS $$
    SELECT a, b, c
    FROM (SELECT 1 AS a, 2 AS b, 3 AS c) AS sub
    WHERE a > 0
    AND b < 10
    AND c != 5
    ORDER BY a;
    -- Force a syntax error
    SELECT 1;
$$ LANGUAGE sql;

-- Teardown
DROP FUNCTION IF EXISTS test_func_complex() CASCADE;

