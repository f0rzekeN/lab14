-- ===== Commit 135 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE VIEW setop_v1 AS SELECT 1+2 UNION ALL SELECT 3+4;

-- === Main Test ===: pg_get_viewdef triggers get_setop_query with colNamesVisible for SELECT output
SELECT pg_get_viewdef('setop_v1'::regclass);

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE ins_rule_t (id INT);
CREATE RULE ins_rule AS ON INSERT TO ins_rule_t DO INSTEAD
  INSERT INTO ins_rule_t VALUES (NEW.id * 2);

-- === Main Test ===: Use OID from pg_rewrite to call pg_get_ruledef
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'ins_rule';

-- === Cleanup ===

-- --- Test Case 3 ---
-- === Initialization ===
CREATE TABLE upd_rule_t (id INT);
INSERT INTO upd_rule_t VALUES (1);
CREATE RULE upd_rule AS ON UPDATE TO upd_rule_t DO INSTEAD
  UPDATE upd_rule_t SET id = NEW.id WHERE id = OLD.id;

-- === Main Test ===: Use OID from pg_rewrite
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'upd_rule';

-- === Cleanup ===

-- --- Test Case 4 ---
-- === Initialization ===
CREATE TABLE del_rule_t (id INT);
INSERT INTO del_rule_t VALUES (1);
CREATE RULE del_rule AS ON DELETE TO del_rule_t DO INSTEAD
  DELETE FROM del_rule_t WHERE id = OLD.id;

-- === Main Test ===: Use OID from pg_rewrite
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'del_rule';

-- === Cleanup ===

