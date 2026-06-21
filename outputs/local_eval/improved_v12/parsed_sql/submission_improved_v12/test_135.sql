-- ===== Commit 135 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_rule_t CASCADE;
CREATE TABLE test_rule_t (id INT);

CREATE VIEW test_rule_v_setop AS SELECT 1+1 AS a UNION SELECT 2+2 AS a;
CREATE VIEW test_rule_v_union_all AS SELECT 1 UNION ALL SELECT 2;
CREATE VIEW test_rule_v_intersect AS (SELECT 3) INTERSECT (SELECT 4);
CREATE VIEW test_rule_v_except AS SELECT 5 EXCEPT SELECT 6;
CREATE VIEW test_rule_v_multi_setop AS (SELECT 1 AS x) UNION (SELECT 2) UNION (SELECT 3);
CREATE VIEW test_rule_v_complex_setop AS (SELECT 1 AS col) UNION (SELECT 2) INTERSECT (SELECT 3);

CREATE VIEW test_rule_v_dml AS SELECT * FROM test_rule_t;
CREATE RULE r_ins AS ON INSERT TO test_rule_v_dml DO INSTEAD INSERT INTO test_rule_t VALUES (NEW.id) RETURNING 1+1;
CREATE RULE r_upd AS ON UPDATE TO test_rule_v_dml DO INSTEAD UPDATE test_rule_t SET id = NEW.id RETURNING 1+1;
CREATE RULE r_del AS ON DELETE TO test_rule_v_dml DO INSTEAD DELETE FROM test_rule_t RETURNING 1+1;

SELECT pg_get_viewdef('test_rule_v_setop'::regclass);
SELECT pg_get_viewdef('test_rule_v_union_all'::regclass);
SELECT pg_get_viewdef('test_rule_v_intersect'::regclass);
SELECT pg_get_viewdef('test_rule_v_except'::regclass);
SELECT pg_get_viewdef('test_rule_v_multi_setop'::regclass);
SELECT pg_get_viewdef('test_rule_v_complex_setop'::regclass);
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename IN ('r_ins', 'r_upd', 'r_del');

DROP VIEW IF EXISTS test_rule_v_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_union_all CASCADE;
DROP VIEW IF EXISTS test_rule_v_intersect CASCADE;
DROP VIEW IF EXISTS test_rule_v_except CASCADE;
DROP VIEW IF EXISTS test_rule_v_multi_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_complex_setop CASCADE;
DROP VIEW IF EXISTS test_rule_v_dml CASCADE;
DROP TABLE IF EXISTS test_rule_t CASCADE;

