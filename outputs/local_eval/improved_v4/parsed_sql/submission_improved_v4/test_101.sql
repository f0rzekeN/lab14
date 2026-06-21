-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP VIEW IF EXISTS v_func_t CASCADE;
DROP VIEW IF EXISTS v_func_alias CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
DROP VIEW IF EXISTS v_nested_cte CASCADE;
DROP VIEW IF EXISTS v_cte_expr CASCADE;
DROP TABLE IF EXISTS dml_base CASCADE;
DROP TABLE IF EXISTS dml_target CASCADE;
DROP TABLE IF EXISTS self_disamb CASCADE;
DROP TABLE IF EXISTS mycte CASCADE;
DROP TABLE IF EXISTS lat_t CASCADE;
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
DROP FUNCTION IF EXISTS custom_gen CASCADE;

CREATE SCHEMA sch1;
CREATE SCHEMA sch2;
CREATE TABLE sch1.conflict_t (id INT);
CREATE TABLE sch2.conflict_t (id INT);
CREATE TABLE self_disamb (id INT);
CREATE TABLE mycte (id INT, val INT);
CREATE TABLE lat_t (x INT);
CREATE TABLE dml_base (id INT);
CREATE TABLE dml_target (id INT);

CREATE FUNCTION custom_gen() RETURNS SETOF int AS $$ SELECT g FROM generate_series(1,5) g $$ LANGUAGE SQL;

-- Views that trigger different RTE kinds in get_rte_alias
CREATE VIEW v_func_t AS SELECT * FROM generate_series(1, 3);
CREATE VIEW v_func_alias AS SELECT * FROM custom_gen() AS cg;
CREATE VIEW v_subq AS SELECT * FROM (SELECT 1 AS a) AS sub;
CREATE VIEW v_vals AS SELECT * FROM (VALUES (1,2), (3,4)) AS v(a, b);
CREATE VIEW v_noalias AS SELECT sch1.conflict_t.id, sch2.conflict_t.id AS id2 FROM sch1.conflict_t, sch2.conflict_t;
CREATE VIEW v_cte_noalias AS WITH mycte AS (SELECT 2 AS id, 20 AS val) SELECT mycte.id, mycte_1.id AS tbl_id FROM mycte, mycte AS mycte_1 WHERE mycte.id = mycte_1.val;
CREATE VIEW v_self_disamb AS SELECT self_disamb.id, self_disamb_1.id AS id2 FROM self_disamb, self_disamb self_disamb_1;
CREATE VIEW v_lat AS SELECT * FROM lat_t, LATERAL (SELECT generate_series(1, lat_t.x)) AS lat(val);
CREATE VIEW v_nested_cte AS SELECT * FROM (WITH nested_cte AS (SELECT 1 AS id) SELECT * FROM nested_cte) AS nested_cte;
CREATE VIEW v_cte_expr AS WITH cte AS (SELECT 1+1 AS expr) SELECT cte.expr FROM cte;

-- Rules with different DML targets and alias scenarios
CREATE RULE rule_ins AS ON INSERT TO dml_base DO INSTEAD INSERT INTO dml_target AS custom_alias VALUES (NEW.id);
CREATE RULE rule_upd_alias AS ON INSERT TO dml_base DO INSTEAD UPDATE dml_target AS upd_alias SET id = 2;
CREATE RULE rule_del_alias AS ON INSERT TO dml_base DO INSTEAD DELETE FROM dml_target AS del_alias;
CREATE RULE rule_sel_func AS ON INSERT TO dml_base DO INSTEAD SELECT * FROM generate_series(1, 3);
CREATE RULE rule_sel_cte AS ON INSERT TO dml_base DO INSTEAD WITH mycte AS (SELECT 1 AS id) SELECT * FROM mycte;
CREATE RULE rule_sel_vals AS ON INSERT TO dml_base DO INSTEAD SELECT * FROM (VALUES (1,2)) AS v(x,y);

CREATE RULE rule_ins_no_as AS ON INSERT TO dml_base DO INSTEAD INSERT INTO dml_target VALUES (NEW.id);
CREATE RULE rule_upd_no_as AS ON UPDATE TO dml_base DO INSTEAD UPDATE dml_target SET id = NEW.id;
CREATE RULE rule_del_no_as AS ON DELETE TO dml_base DO INSTEAD DELETE FROM dml_target;

CREATE RULE rule_ins_cte AS ON INSERT TO dml_base DO INSTEAD INSERT INTO dml_target SELECT * FROM (WITH cte AS (SELECT 1 AS id) SELECT * FROM cte) AS sub;

-- Deparse all views and rules
SELECT pg_get_viewdef('v_func_t'::regclass);
SELECT pg_get_viewdef('v_func_alias'::regclass);
SELECT pg_get_viewdef('v_subq'::regclass);
SELECT pg_get_viewdef('v_vals'::regclass);
SELECT pg_get_viewdef('v_noalias'::regclass);
SELECT pg_get_viewdef('v_cte_noalias'::regclass);
SELECT pg_get_viewdef('v_self_disamb'::regclass);
SELECT pg_get_viewdef('v_lat'::regclass);
SELECT pg_get_viewdef('v_nested_cte'::regclass);
SELECT pg_get_viewdef('v_cte_expr'::regclass);

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename IN (
    'rule_ins', 'rule_upd_alias', 'rule_del_alias', 'rule_sel_func', 'rule_sel_cte',
    'rule_ins_no_as', 'rule_upd_no_as', 'rule_del_no_as', 'rule_ins_cte', 'rule_sel_vals'
);

DROP VIEW IF EXISTS v_func_t CASCADE;
DROP VIEW IF EXISTS v_func_alias CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
DROP VIEW IF EXISTS v_nested_cte CASCADE;
DROP VIEW IF EXISTS v_cte_expr CASCADE;

DROP TABLE IF EXISTS dml_base CASCADE;
DROP TABLE IF EXISTS dml_target CASCADE;
DROP TABLE IF EXISTS self_disamb CASCADE;
DROP TABLE IF EXISTS mycte CASCADE;
DROP TABLE IF EXISTS lat_t CASCADE;
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
DROP FUNCTION IF EXISTS custom_gen CASCADE;

