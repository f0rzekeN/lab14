-- ===== Commit 135 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP VIEW IF EXISTS setop_v1 CASCADE;
CREATE VIEW setop_v1 AS SELECT 1+2 UNION ALL SELECT 3+4;

-- Execution: pg_get_viewdef triggers get_setop_query with colNamesVisible for SELECT output
SELECT pg_get_viewdef('setop_v1'::regclass);

-- Teardown
DROP VIEW IF EXISTS setop_v1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS ins_rule_t CASCADE;
CREATE TABLE ins_rule_t (id INT);
CREATE RULE ins_rule AS ON INSERT TO ins_rule_t DO INSTEAD
  INSERT INTO ins_rule_t VALUES (NEW.id * 2);

-- Execution: Use OID from pg_rewrite to call pg_get_ruledef
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'ins_rule';

-- Teardown
DROP TABLE IF EXISTS ins_rule_t CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS upd_rule_t CASCADE;
CREATE TABLE upd_rule_t (id INT);
INSERT INTO upd_rule_t VALUES (1);
CREATE RULE upd_rule AS ON UPDATE TO upd_rule_t DO INSTEAD
  UPDATE upd_rule_t SET id = NEW.id WHERE id = OLD.id;

-- Execution: Use OID from pg_rewrite
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'upd_rule';

-- Teardown
DROP TABLE IF EXISTS upd_rule_t CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS del_rule_t CASCADE;
CREATE TABLE del_rule_t (id INT);
INSERT INTO del_rule_t VALUES (1);
CREATE RULE del_rule AS ON DELETE TO del_rule_t DO INSTEAD
  DELETE FROM del_rule_t WHERE id = OLD.id;

-- Execution: Use OID from pg_rewrite
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'del_rule';

-- Teardown
DROP TABLE IF EXISTS del_rule_t CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS rule_base CASCADE;
DROP TABLE IF EXISTS rule_log CASCADE;
CREATE TABLE rule_base (id INT PRIMARY KEY, val INT);
CREATE TABLE rule_log (id INT, val INT, op TEXT, ts TIMESTAMP DEFAULT now());
CREATE RULE rule_ins AS ON INSERT TO rule_base DO ALSO INSERT INTO rule_log VALUES (NEW.id, NEW.val, 'INSERT');
CREATE RULE rule_upd AS ON UPDATE TO rule_base DO ALSO INSERT INTO rule_log VALUES (NEW.id, NEW.val, 'UPDATE');
CREATE RULE rule_del AS ON DELETE TO rule_base DO ALSO INSERT INTO rule_log VALUES (OLD.id, OLD.val, 'DELETE');

-- Execution: Trigger rules + pg_get_ruledef deparsing
INSERT INTO rule_base VALUES (1, 100);
UPDATE rule_base SET val = 200 WHERE id = 1;
DELETE FROM rule_base WHERE id = 1;
SELECT pg_get_ruledef(r.oid) FROM pg_rewrite r JOIN pg_class c ON r.ev_class = c.oid WHERE c.relname = 'rule_base';

-- Teardown
DROP RULE rule_ins ON rule_base;
DROP RULE rule_upd ON rule_base;
DROP RULE rule_del ON rule_base;
DROP TABLE IF EXISTS rule_log CASCADE;
DROP TABLE IF EXISTS rule_base CASCADE;

