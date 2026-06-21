-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Initialization of target infrastructure
DROP TABLE IF EXISTS tb_primary_log CASCADE;
DROP TABLE IF EXISTS tb_audit_trail CASCADE;
CREATE TABLE tb_primary_log (record_id INT, status_code INT);
CREATE TABLE tb_audit_trail (audit_key INT, metric_val INT);

-- Pre-populate audit table to enable UPDATE matching
INSERT INTO tb_audit_trail VALUES (88, 999);

-- Create an auto-updatable view over the primary table
CREATE VIEW vw_log_interface AS SELECT * FROM tb_primary_log;

-- Attach DO ALSO rule 1: Product query is an INSERT
CREATE RULE rule_audit_append AS ON INSERT TO vw_log_interface
  DO ALSO INSERT INTO tb_audit_trail VALUES (DEFAULT, DEFAULT);

-- Attach DO ALSO rule 2: Product query is an UPDATE containing a VALUES expression
CREATE RULE rule_audit_modify AS ON INSERT TO vw_log_interface
  DO ALSO UPDATE tb_audit_trail SET metric_val = map.v
  FROM (VALUES (88, DEFAULT)) AS map(k, v)
  WHERE tb_audit_trail.audit_key = map.k;

-- Execution: Fire the multi-row insert into the view with DEFAULT values.
-- This forces the planner to rewrite the product queries and nullify unresolved DEFAULTs.
INSERT INTO vw_log_interface VALUES (88, 200), (DEFAULT, 500);

-- Clean up the environment
DROP VIEW vw_log_interface CASCADE;
DROP TABLE tb_primary_log CASCADE;
DROP TABLE tb_audit_trail CASCADE;

-- --- Test Case 2 ---
-- Initialize base table with default constraints
DROP TABLE IF EXISTS tb_config_params CASCADE;
CREATE TABLE tb_config_params (conf_id INT, conf_val INT DEFAULT 42);

-- Create the updatable view
CREATE VIEW vw_config_access AS SELECT conf_id, conf_val FROM tb_config_params;

-- Execution: Multi-row insert passing DEFAULT down to the auto-updatable view
INSERT INTO vw_config_access (conf_id, conf_val)
VALUES (1001, DEFAULT), (1002, 84), (1003, DEFAULT);

-- Clean up the environment
DROP VIEW vw_config_access CASCADE;
DROP TABLE tb_config_params CASCADE;

