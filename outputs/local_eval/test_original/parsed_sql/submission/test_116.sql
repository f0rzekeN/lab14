-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_norm_t1 CASCADE;
CREATE TABLE test_norm_t1 (id INT);

-- Execution: Trigger syntax error transpose within ActivePortal context safely
DO $$
BEGIN
    BEGIN
        EXECUTE 'CREATE OR REPLACE FUNCTION test_bad_func_normal() RETURNS INT AS $func$
        BEGIN
            -- Syntax error: missing semicolon
            RETURN 1
        END;
        $func$ LANGUAGE plpgsql;';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected syntax error caught successfully in normal session: %', SQLERRM;
    END;
END;
$$;

-- Teardown
DROP TABLE IF EXISTS test_norm_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup &amp; Execution: Trigger syntax error transpose in a worker context (no ActivePortal)
DO $$
DECLARE
    v_wal_level text;
    v_port text;
    v_conn text;
BEGIN
    SELECT setting INTO v_wal_level FROM pg_settings WHERE name = 'wal_level';
    IF v_wal_level = 'logical' THEN
        RAISE NOTICE 'wal_level is logical, executing replication worker test...';

        BEGIN
            EXECUTE 'DROP SUBSCRIPTION IF EXISTS test_sub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        BEGIN
            EXECUTE 'DROP PUBLICATION IF EXISTS test_pub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        EXECUTE 'DROP TABLE IF EXISTS test_repl_116 CASCADE';
        EXECUTE 'CREATE TABLE test_repl_116 (id INT PRIMARY KEY, val TEXT)';

        -- Allow creation of syntactically invalid function body without immediate validation error
        EXECUTE 'SET check_function_bodies = off';
        EXECUTE 'CREATE OR REPLACE FUNCTION test_repl_bad_fn() RETURNS TRIGGER AS $func$
        BEGIN
            -- Syntax error inside PL/pgSQL
            RETURN 1
        END;
        $func$ LANGUAGE plpgsql';
        EXECUTE 'SET check_function_bodies = on';

        EXECUTE 'CREATE TRIGGER t_bad_trig BEFORE INSERT ON test_repl_116 FOR EACH ROW EXECUTE FUNCTION test_repl_bad_fn()';
        EXECUTE 'ALTER TABLE test_repl_116 ENABLE ALWAYS TRIGGER t_bad_trig';

        EXECUTE 'CREATE PUBLICATION test_pub_116 FOR TABLE test_repl_116';

        -- Dynamically resolve the port to construct connection string
        SELECT setting INTO v_port FROM pg_settings WHERE name = 'port';
        v_conn := 'host=127.0.0.1 port=' || v_port || ' dbname=' || current_database() || ' user=' || current_user;

        BEGIN
            EXECUTE 'CREATE SUBSCRIPTION test_sub_116 CONNECTION ''' || v_conn || ''' PUBLICATION test_pub_116 WITH (connect = true, create_slot = true)';
            EXECUTE 'INSERT INTO test_repl_116 VALUES (1, ''trigger_err'')';
            -- Allow asynchronous replication worker a moment to process and hit the C code path
            PERFORM pg_sleep(1.0);
        EXCEPTION WHEN OTHERS THEN
            RAISE NOTICE 'Could not run logical replication worker test path: %', SQLERRM;
        END;

        -- Cleanup logical replication objects safely
        BEGIN
            EXECUTE 'DROP SUBSCRIPTION IF EXISTS test_sub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        BEGIN
            EXECUTE 'DROP PUBLICATION IF EXISTS test_pub_116';
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        EXECUTE 'DROP TABLE IF EXISTS test_repl_116 CASCADE';
        EXECUTE 'DROP FUNCTION IF EXISTS test_repl_bad_fn() CASCADE';
    ELSE
        RAISE NOTICE 'wal_level is not logical, skipping logical replication worker test.';
    END IF;
END;
$$;

