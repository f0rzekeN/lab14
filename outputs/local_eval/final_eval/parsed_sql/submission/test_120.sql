-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Build base table, an updatable view, and a log table
DROP VIEW IF EXISTS updatable_view CASCADE;
DROP TABLE IF EXISTS base_table CASCADE;
DROP TABLE IF EXISTS log_table CASCADE;

CREATE TABLE base_table (
    id INT,
    val1 TEXT,
    val2 TEXT DEFAULT 'base_default'
);
CREATE VIEW updatable_view AS SELECT id, val1, val2 FROM base_table;

CREATE TABLE log_table (
    id INT,
    action_desc TEXT DEFAULT 'logged'
);

-- Attach a DO ALSO rule to the updatable view on INSERT
CREATE RULE view_ins_rule AS ON INSERT TO updatable_view
DO ALSO INSERT INTO log_table (id, action_desc) VALUES (NEW.id, DEFAULT);

-- Execution:
-- Insert multi-row VALUES involving DEFAULT tokens into the updatable view.
-- This triggers rewriteValuesRTE for the primary query and rewriteValuesRTEToNulls for the product query.
INSERT INTO updatable_view (id, val1, val2) VALUES
(1, 'value_a', DEFAULT),
(2, 'value_b', 'custom_value');

-- Teardown
DROP VIEW IF EXISTS updatable_view CASCADE;
DROP TABLE IF EXISTS base_table CASCADE;
DROP TABLE IF EXISTS log_table CASCADE;

