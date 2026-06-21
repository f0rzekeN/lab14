\pset pager off
SET statement_timeout = 5000;
SET lock_timeout = 1000;
SET idle_in_transaction_session_timeout = 5000;

-- ===== Test Case 1 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS ex_rule_src CASCADE;
DROP TABLE IF EXISTS ex_rule_log CASCADE;
CREATE TABLE ex_rule_src (id int, note text);
CREATE TABLE ex_rule_log (id int, note text);
CREATE RULE ex_rule_insert AS
  ON INSERT TO ex_rule_src
  DO ALSO INSERT INTO ex_rule_log AS log_alias VALUES (NEW.id, NEW.note);

-- Execution
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'ex_rule_insert';

-- Teardown
DROP TABLE IF EXISTS ex_rule_src CASCADE;
DROP TABLE IF EXISTS ex_rule_log CASCADE;

-- ===== Test Case 2 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS ex_rule_src CASCADE;
DROP TABLE IF EXISTS ex_rule_log CASCADE;
CREATE TABLE ex_rule_src (id int primary key, note text);
CREATE TABLE ex_rule_log (id int primary key, note text);
INSERT INTO ex_rule_log VALUES (1, 'old');
CREATE RULE ex_rule_update AS
  ON UPDATE TO ex_rule_src
  DO ALSO UPDATE ex_rule_log AS log_alias SET note = NEW.note WHERE log_alias.id = NEW.id;

-- Execution
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'ex_rule_update';

-- Teardown
DROP TABLE IF EXISTS ex_rule_src CASCADE;
DROP TABLE IF EXISTS ex_rule_log CASCADE;

-- ===== Test Case 3 (commit 101) =====
-- Setup
DROP TABLE IF EXISTS ex_rule_src CASCADE;
DROP TABLE IF EXISTS ex_rule_log CASCADE;
CREATE TABLE ex_rule_src (id int primary key, note text);
CREATE TABLE ex_rule_log (id int primary key, note text);
INSERT INTO ex_rule_log VALUES (1, 'to delete');
CREATE RULE ex_rule_delete AS
  ON DELETE TO ex_rule_src
  DO ALSO DELETE FROM ex_rule_log AS log_alias WHERE log_alias.id = OLD.id;

-- Execution
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'ex_rule_delete';

-- Teardown
DROP TABLE IF EXISTS ex_rule_src CASCADE;
DROP TABLE IF EXISTS ex_rule_log CASCADE;

