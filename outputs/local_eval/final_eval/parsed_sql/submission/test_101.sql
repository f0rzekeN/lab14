-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_ruleutils CASCADE;
CREATE TABLE test_ruleutils (id INT, val TEXT);

-- Execution: Trigger get_insert_query_def and get_rte_alias
EXPLAIN VERBOSE INSERT INTO test_ruleutils AS t_alias VALUES (1, 'A');

-- Execution: Trigger get_update_query_def and get_rte_alias
EXPLAIN VERBOSE UPDATE test_ruleutils AS t_alias SET val = 'B' WHERE t_alias.id = 1;

-- Execution: Trigger get_delete_query_def and get_rte_alias
EXPLAIN VERBOSE DELETE FROM test_ruleutils AS t_alias WHERE t_alias.id = 1;

-- Teardown
DROP TABLE test_ruleutils CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_cte_dml CASCADE;
CREATE TABLE test_cte_dml (a INT);
INSERT INTO test_cte_dml VALUES (1);

-- Execution: Use EXPLAIN VERBOSE to deparse a WITH query containing an UPDATE with alias
EXPLAIN VERBOSE
WITH target_alias AS (
    UPDATE test_cte_dml AS target_alias SET a = a + 1 RETURNING *
)
SELECT * FROM target_alias AS outer_alias;

-- Teardown
DROP TABLE test_cte_dml CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_rule_target CASCADE;
CREATE TABLE test_rule_target (a INT);

CREATE RULE test_rule_dml AS ON UPDATE TO test_rule_target DO INSTEAD
    WITH cte_test AS (SELECT 1 AS c)
    INSERT INTO test_rule_target AS tgt
    SELECT * FROM (VALUES (1)) AS v(x)
    JOIN generate_series(1, 1) AS g(y) ON true
    JOIN cte_test ON true;

-- Execution: Deparse the rule to hit all get_rte_alias RTE branches
SELECT pg_get_ruledef('test_rule_dml'::regclass);

-- Teardown
DROP TABLE test_rule_target CASCADE;

