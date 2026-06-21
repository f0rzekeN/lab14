-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP VIEW IF EXISTS v_func_t CASCADE;
DROP VIEW IF EXISTS v_func_alias CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
DROP VIEW IF EXISTS v_nested_cte CASCADE;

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

-- [1] Views representing different RTE scenarios (From successful first attempt)
CREATE VIEW v_func_t AS SELECT * FROM generate_series(1, 3);
CREATE VIEW v_func_alias AS SELECT * FROM custom_gen() AS cg;
CREATE VIEW v_subq AS SELECT * FROM (SELECT 1 AS a) AS sub;
CREATE VIEW v_vals AS SELECT * FROM (VALUES (1,2), (3,4)) AS v(a, b);
-- Forces RTE_RELATION alias renaming (Line 10537 covered!)
CREATE VIEW v_noalias AS SELECT sch1.conflict_t.id, sch2.conflict_t.id AS id2 FROM sch1.conflict_t, sch2.conflict_t;
CREATE VIEW v_cte_noalias AS WITH mycte AS (SELECT 2 AS id, 20 AS val) SELECT mycte.id, mycte_1.id AS tbl_id FROM mycte, mycte AS mycte_1 WHERE mycte.id = mycte_1.val;
CREATE VIEW v_self_disamb AS SELECT self_disamb.id, self_disamb_1.id AS id2 FROM self_disamb, self_disamb self_disamb_1;
CREATE VIEW v_lat AS SELECT * FROM lat_t, LATERAL (SELECT generate_series(1, lat_t.x)) AS lat(val);
CREATE VIEW v_nested_cte AS SELECT * FROM (WITH nested_cte AS (SELECT 1 AS id) SELECT * FROM nested_cte) AS nested_cte;

-- [2] DML Rules (Target alias coverage)
-- INSERT Target alias (use_as = true)
CREATE RULE rule_ins AS ON INSERT TO dml_base DO INSTEAD
    INSERT INTO dml_target AS custom_alias VALUES (NEW.id);

-- UPDATE Target alias (use_as = false, printalias = true)
CREATE RULE rule_upd_alias AS ON INSERT TO dml_base DO INSTEAD
    UPDATE dml_target AS upd_alias SET id = 2;

-- DELETE Target alias (use_as = false, printalias = true)
CREATE RULE rule_del_alias AS ON INSERT TO dml_base DO INSTEAD
    DELETE FROM dml_target AS del_alias;

-- [3] SELECT Actions inside ON INSERT Rules (Bypasses colinfo->printaliases = true)
-- Forces RTE_FUNCTION branch without printaliases blocking (Line 10547 covered!)
CREATE RULE rule_sel_func AS ON INSERT TO dml_base DO INSTEAD
    SELECT * FROM generate_series(1, 3);

-- Forces RTE_CTE branch without printaliases blocking (Line 10555/10562 covered!)
CREATE RULE rule_sel_cte AS ON INSERT TO dml_base DO INSTEAD
    WITH mycte AS (SELECT 1 AS id)
    SELECT * FROM mycte;

-- Execution: Trigger ruleutils deparsing
SELECT pg_get_viewdef('v_func_t'::regclass);
SELECT pg_get_viewdef('v_func_alias'::regclass);
SELECT pg_get_viewdef('v_subq'::regclass);
SELECT pg_get_viewdef('v_vals'::regclass);
SELECT pg_get_viewdef('v_noalias'::regclass);
SELECT pg_get_viewdef('v_cte_noalias'::regclass);
SELECT pg_get_viewdef('v_self_disamb'::regclass);
SELECT pg_get_viewdef('v_lat'::regclass);
SELECT pg_get_viewdef('v_nested_cte'::regclass);

SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_ins';
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_upd_alias';
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_del_alias';
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_sel_func';
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'rule_sel_cte';

-- Teardown
DROP VIEW IF EXISTS v_func_t CASCADE;
DROP VIEW IF EXISTS v_func_alias CASCADE;
DROP VIEW IF EXISTS v_subq CASCADE;
DROP VIEW IF EXISTS v_vals CASCADE;
DROP VIEW IF EXISTS v_noalias CASCADE;
DROP VIEW IF EXISTS v_cte_noalias CASCADE;
DROP VIEW IF EXISTS v_self_disamb CASCADE;
DROP VIEW IF EXISTS v_lat CASCADE;
DROP VIEW IF EXISTS v_nested_cte CASCADE;

DROP TABLE IF EXISTS dml_base CASCADE;
DROP TABLE IF EXISTS dml_target CASCADE;
DROP TABLE IF EXISTS self_disamb CASCADE;
DROP TABLE IF EXISTS mycte CASCADE;
DROP TABLE IF EXISTS lat_t CASCADE;
DROP SCHEMA IF EXISTS sch1 CASCADE;
DROP SCHEMA IF EXISTS sch2 CASCADE;
DROP FUNCTION IF EXISTS custom_gen CASCADE;

