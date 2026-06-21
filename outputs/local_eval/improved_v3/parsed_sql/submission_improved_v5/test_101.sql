-- ===== Commit 101 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS quantum_put_opt CASCADE;
CREATE TABLE quantum_put_opt (key_id INT, payload_text TEXT);

-- Execution
-- This triggers get_insert_query_def -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) INSERT INTO quantum_put_opt AS q_alias (key_id, payload_text) VALUES (1, 'test');

-- Teardown
DROP TABLE IF EXISTS quantum_put_opt CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS quantum_mod_opt CASCADE;
CREATE TABLE quantum_mod_opt (key_id INT, payload_text TEXT);
INSERT INTO quantum_mod_opt VALUES (1, 'old');

-- Execution
-- This triggers get_update_query_def -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) UPDATE quantum_mod_opt AS q_alias SET payload_text = 'new' WHERE key_id = 1;

-- Teardown
DROP TABLE IF EXISTS quantum_mod_opt CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS quantum_del_opt CASCADE;
CREATE TABLE quantum_del_opt (key_id INT, payload_text TEXT);
INSERT INTO quantum_del_opt VALUES (1, 'test');

-- Execution
-- This triggers get_delete_query_def -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) DELETE FROM quantum_del_opt AS q_alias WHERE key_id = 1;

-- Teardown
DROP TABLE IF EXISTS quantum_del_opt CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS quantum_get_opt CASCADE;
CREATE TABLE quantum_get_opt (key_id INT);
INSERT INTO quantum_get_opt VALUES (1);

-- Execution
-- This triggers get_from_clause_item -> get_rte_alias with rte->alias != NULL
EXPLAIN (VERBOSE, COSTS OFF) SELECT * FROM quantum_get_opt AS q_alias;

-- Teardown
DROP TABLE IF EXISTS quantum_get_opt CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS quantum_chain_opt CASCADE;
CREATE TABLE quantum_chain_opt (key_id INT);
INSERT INTO quantum_chain_opt VALUES (1);

-- Execution
-- This triggers get_from_clause_item -> get_rte_alias for a CTE reference.
-- The CTE 'cte_block' acts as an RTE_CTE. The logic checks if refname differs from ctename.
EXPLAIN (VERBOSE, COSTS OFF) WITH cte_block AS (SELECT * FROM quantum_chain_opt) SELECT * FROM cte_block;

-- Teardown
DROP TABLE IF EXISTS quantum_chain_opt CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS flux_node_alpha CASCADE;
DROP TABLE IF EXISTS flux_node_beta CASCADE;
CREATE TABLE flux_node_alpha (col_u int);
CREATE TABLE flux_node_beta (col_v int);
CREATE VIEW flux_v_stream AS SELECT * FROM flux_node_alpha;
CREATE RULE flux_rule_override AS
  ON INSERT TO flux_v_stream
  DO INSTEAD WITH cte_temp AS (SELECT 1 AS col_w)
    INSERT INTO flux_node_beta AS target_rename
    SELECT cte_temp.col_w FROM cte_temp;

-- Execution: deparse the rule, triggering INSERT alias handling and colNamesVisible
SELECT pg_get_ruledef(oid) FROM pg_rewrite WHERE rulename = 'flux_rule_override';

-- Teardown
DROP RULE IF EXISTS flux_rule_override ON flux_v_stream CASCADE;
DROP VIEW IF EXISTS flux_v_stream CASCADE;
DROP TABLE IF EXISTS flux_node_alpha CASCADE;
DROP TABLE IF EXISTS flux_node_beta CASCADE;

-- --- Test Case 7 ---
-- Setup
DROP TABLE IF EXISTS nexus_matrix_a CASCADE;
DROP TABLE IF EXISTS nexus_matrix_b CASCADE;
CREATE TABLE nexus_matrix_a (pos_x int, pos_y int);
CREATE TABLE nexus_matrix_b (pos_x int, pos_y int);
INSERT INTO nexus_matrix_a VALUES (1,1), (2,3);
INSERT INTO nexus_matrix_b VALUES (2,2), (4,4);

CREATE VIEW nexus_v_matrix AS
  SELECT * FROM nexus_matrix_a WHERE (pos_x, pos_y) > (1, 2)
  UNION
  SELECT * FROM nexus_matrix_b WHERE (pos_x, pos_y) < (3, 4);

-- Execution: deparse the view, exercising row-comparison list and setop paths
SELECT pg_get_viewdef('nexus_v_matrix');

-- Teardown
DROP VIEW IF EXISTS nexus_v_matrix CASCADE;
DROP TABLE IF EXISTS nexus_matrix_a CASCADE;
DROP TABLE IF EXISTS nexus_matrix_b CASCADE;

-- --- Test Case 8 ---
DROP VIEW IF EXISTS orbit_projection_v CASCADE;
DROP FUNCTION IF EXISTS orbit_generate_metrics(int) CASCADE;
CREATE FUNCTION orbit_generate_metrics(val_limit int) RETURNS TABLE(metric_val int)
LANGUAGE SQL
AS $$
  SELECT generate_series(1, val_limit)
$$;
CREATE VIEW orbit_projection_v AS
WITH orbit_temp_set AS (
  SELECT 1 AS output_col
)
SELECT *
FROM orbit_generate_metrics(2),
     (VALUES (1, 10), (2, 20)) AS orbit_literal_rows(param_i, param_j),
     (SELECT output_col FROM orbit_temp_set) AS orbit_nested_query;
SELECT pg_get_viewdef('orbit_projection_v'::regclass, true);
DROP VIEW IF EXISTS orbit_projection_v CASCADE;
DROP FUNCTION IF EXISTS orbit_generate_metrics(int) CASCADE;

-- --- Test Case 9 ---
DROP VIEW IF EXISTS helix_data_v CASCADE;
DROP TABLE IF EXISTS helix_data_store CASCADE;
DROP TABLE IF EXISTS helix_audit_log CASCADE;
CREATE TABLE helix_data_store (key_id int PRIMARY KEY, payload_val int);
CREATE TABLE helix_audit_log (key_id int, payload_val int);
CREATE VIEW helix_data_v AS SELECT key_id, payload_val FROM helix_data_store;
CREATE RULE helix_trigger_rule AS
  ON INSERT TO helix_data_v
  DO INSTEAD
  INSERT INTO helix_audit_log AS helix_log_rename (key_id, payload_val)
  SELECT NEW.key_id, NEW.payload_val
  RETURNING helix_log_rename.key_id, helix_log_rename.payload_val;
SELECT pg_get_ruledef(oid)
FROM pg_rewrite
WHERE rulename = 'helix_trigger_rule';
DROP VIEW IF EXISTS helix_data_v CASCADE;
DROP TABLE IF EXISTS helix_data_store CASCADE;
DROP TABLE IF EXISTS helix_audit_log CASCADE;

-- --- Test Case 10 ---
DROP VIEW IF EXISTS prism_v_relation CASCADE;
DROP VIEW IF EXISTS prism_v_generator CASCADE;
DROP VIEW IF EXISTS prism_v_constants CASCADE;
DROP VIEW IF EXISTS prism_v_with_expr CASCADE;
DROP SCHEMA IF EXISTS prism_namespace_one CASCADE;
DROP SCHEMA IF EXISTS prism_namespace_two CASCADE;
CREATE SCHEMA prism_namespace_one;
CREATE SCHEMA prism_namespace_two;
CREATE TABLE prism_namespace_one.shared_ident (key_id int);
CREATE TABLE prism_namespace_two.shared_ident (key_id int);
CREATE VIEW prism_v_relation AS
  SELECT *
  FROM prism_namespace_one.shared_ident
  JOIN prism_namespace_two.shared_ident USING (key_id);
CREATE VIEW prism_v_generator AS
  SELECT *
  FROM generate_series(1, 3);
CREATE VIEW prism_v_constants AS
  VALUES (1, 'a'), (2, 'b');
CREATE VIEW prism_v_with_expr AS
  WITH shared_ident AS (SELECT 1 AS key_id)
  SELECT *
  FROM shared_ident
  JOIN prism_namespace_one.shared_ident USING (key_id);
SELECT pg_get_viewdef('prism_v_relation'::regclass, true);
SELECT pg_get_viewdef('prism_v_generator'::regclass, true);
SELECT pg_get_viewdef('prism_v_constants'::regclass, true);
SELECT pg_get_viewdef('prism_v_with_expr'::regclass, true);
DROP VIEW IF EXISTS prism_v_relation CASCADE;
DROP VIEW IF EXISTS prism_v_generator CASCADE;
DROP VIEW IF EXISTS prism_v_constants CASCADE;
DROP VIEW IF EXISTS prism_v_with_expr CASCADE;
DROP SCHEMA IF EXISTS prism_namespace_one CASCADE;
DROP SCHEMA IF EXISTS prism_namespace_two CASCADE;

-- --- Test Case 11 ---
DROP VIEW IF EXISTS spectrum_v_srf CASCADE;
CREATE VIEW spectrum_v_srf AS
  SELECT 1 AS indicator
  FROM generate_series(1, 3);
SELECT pg_get_viewdef('spectrum_v_srf'::regclass, true);
DROP VIEW IF EXISTS spectrum_v_srf CASCADE;

-- --- Test Case 12 ---
DROP VIEW IF EXISTS spectrum_v_vals CASCADE;
CREATE VIEW spectrum_v_vals AS
  SELECT 1 AS indicator
  FROM (VALUES (1), (2));
SELECT pg_get_viewdef('spectrum_v_vals'::regclass, true);
DROP VIEW IF EXISTS spectrum_v_vals CASCADE;

-- --- Test Case 13 ---
DROP VIEW IF EXISTS spectrum_v_recurs CASCADE;
CREATE VIEW spectrum_v_recurs AS
WITH spectrum_duplicate_cte AS (
  SELECT 1 AS key_id
)
SELECT 1 AS indicator
FROM spectrum_duplicate_cte
WHERE EXISTS (
  WITH spectrum_duplicate_cte AS (
    SELECT 2 AS key_id
  )
  SELECT 1
  FROM spectrum_duplicate_cte
);
SELECT pg_get_viewdef('spectrum_v_recurs'::regclass, true);
DROP VIEW IF EXISTS spectrum_v_recurs CASCADE;

-- --- Test Case 14 ---
DROP VIEW IF EXISTS vertex_v_pairs CASCADE;
DROP FUNCTION IF EXISTS vertex_retrieve_coords() CASCADE;
DROP TYPE IF EXISTS vertex_coordinate_type CASCADE;
CREATE TYPE vertex_coordinate_type AS (coord_u int, coord_v int);
CREATE FUNCTION vertex_retrieve_coords() RETURNS SETOF vertex_coordinate_type
LANGUAGE SQL
AS $$
  SELECT raw_tbl.val_u, raw_tbl.val_v
  FROM (VALUES (1, 10), (2, 20)) AS raw_tbl(val_u, val_v)
$$;
CREATE VIEW vertex_v_pairs AS
  SELECT *
  FROM vertex_retrieve_coords();
SELECT pg_get_viewdef('vertex_v_pairs'::regclass, true);
DROP VIEW IF EXISTS vertex_v_pairs CASCADE;
DROP FUNCTION IF EXISTS vertex_retrieve_coords() CASCADE;
DROP TYPE IF EXISTS vertex_coordinate_type CASCADE;

-- --- Test Case 15 ---
DROP VIEW IF EXISTS vertex_v_raw CASCADE;
CREATE VIEW vertex_v_raw(pos_x, pos_y) AS
  VALUES (1, 'alpha'), (2, 'beta');
SELECT pg_get_viewdef('vertex_v_raw'::regclass, true);
DROP VIEW IF EXISTS vertex_v_raw CASCADE;

-- --- Test Case 16 ---
DROP VIEW IF EXISTS zenith_v_anonymous CASCADE;
DROP FUNCTION IF EXISTS zenith_sequence_maker(int) CASCADE;
CREATE FUNCTION zenith_sequence_maker(upper_bound int) RETURNS SETOF int
LANGUAGE SQL
STABLE
AS $$ SELECT generate_series(1, upper_bound) $$;
CREATE VIEW zenith_v_anonymous AS
  SELECT zenith_sequence_maker
  FROM zenith_sequence_maker(3);
SELECT pg_get_viewdef('zenith_v_anonymous'::regclass, true);
DROP VIEW IF EXISTS zenith_v_anonymous CASCADE;
DROP FUNCTION IF EXISTS zenith_sequence_maker(int) CASCADE;

