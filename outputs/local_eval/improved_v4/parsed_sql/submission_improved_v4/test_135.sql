-- ===== Commit 135 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_rule_t CASCADE;
CREATE TABLE test_rule_t (id INT);

-- Create set operation views with expression columns
CREATE VIEW v_setop_expr AS SELECT 1+1 AS a UNION SELECT 2+2 AS a;
CREATE VIEW v_setop_multi AS SELECT 1, 2 UNION SELECT 3, 4;
CREATE VIEW v_setop_nested AS (SELECT 1 AS x) INTERSECT (SELECT 2 AS x);
CREATE VIEW v_setop_except SELECT 5 AS y EXCEPT SELECT 6 AS y;

-- Deparse the setop queries
SELECT pg_get_viewdef('v_setop_expr'::regclass);
SELECT pg_get_viewdef('v_setop_multi'::regclass);
SELECT pg_get_viewdef('v_setop_nested'::regclass);
SELECT pg_get_viewdef('v_setop_except'::regclass);

-- Also test with rules that include set operations
CREATE VIEW v_rule_setop AS SELECT * FROM test_rule_t;
CREATE RULE r_ins_setop AS ON INSERT TO v_rule_setop DO INSTEAD
    SELECT * FROM (SELECT 1 AS id UNION SELECT 2 AS id) AS sub;

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'r_ins_setop';

DROP VIEW IF EXISTS v_setop_expr CASCADE;
DROP VIEW IF EXISTS v_setop_multi CASCADE;
DROP VIEW IF EXISTS v_setop_nested CASCADE;
DROP VIEW IF EXISTS v_setop_except CASCADE;
DROP VIEW IF EXISTS v_rule_setop CASCADE;
DROP TABLE IF EXISTS test_rule_t CASCADE;

