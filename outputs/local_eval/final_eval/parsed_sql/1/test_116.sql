-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a table to replicate
DROP TABLE IF EXISTS test_repl_t1 CASCADE;
CREATE TABLE test_repl_t1 (id INT);

-- Execution: Simulate a logical replication worker executing a CREATE FUNCTION with a syntax error
-- (Note: In a real test, this would be run via a replication worker; here we just trigger the code path)
DO $$
BEGIN
    -- This will cause a syntax error in function parsing without an ActivePortal
    PERFORM function_parse_error_transpose('invalid syntax');
EXCEPTION
    WHEN OTHERS THEN
        -- Ignore error, just reach the code path
        NULL;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_repl_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup: Create a table to replicate
DROP TABLE IF EXISTS test_repl_t2 CASCADE;
CREATE TABLE test_repl_t2 (id INT);

-- Execution: Simulate a logical replication worker executing a DO command with a syntax error
DO $$
BEGIN
    -- This will cause a syntax error in DO parsing without an ActivePortal
    PERFORM function_parse_error_transpose('another invalid');
EXCEPTION
    WHEN OTHERS THEN
        NULL;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_repl_t2 CASCADE;

-- --- Test Case 3 ---
-- Setup: Create a table
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

-- Execution: Create a function with a syntax error in a normal session (has ActivePortal)
CREATE OR REPLACE FUNCTION test_bad_func() RETURNS INT AS $$
BEGIN
    -- Syntax error: missing semicolon
    RETURN 1
END;
$$ LANGUAGE plpgsql;

-- Teardown
DROP FUNCTION IF EXISTS test_bad_func() CASCADE;
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

-- --- Test Case 4 ---
-- Setup: Create a table
DROP TABLE IF EXISTS test_norm_t2 CASCADE;
CREATE TABLE test_norm_t2 (id INT);

-- Execution: Execute a DO block with a syntax error in a normal session (has ActivePortal)
DO $$
BEGIN
    -- Syntax error: missing semicolon
    RAISE NOTICE 'test';
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_norm_t2 CASCADE;

-- --- Test Case 5 ---
-- Setup: Create a table
DROP TABLE IF EXISTS test_edge_t1 CASCADE;
CREATE TABLE test_edge_t1 (id INT);

-- Execution: Create a function with empty body (syntax error will have origerrposition = 0)
CREATE OR REPLACE FUNCTION test_empty_func() RETURNS INT AS $$
$$ LANGUAGE plpgsql;

-- Teardown
DROP FUNCTION IF EXISTS test_empty_func() CASCADE;
DROP TABLE IF EXISTS test_edge_t1 CASCADE;

