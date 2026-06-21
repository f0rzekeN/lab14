-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS base_table CASCADE;
DROP VIEW IF EXISTS updatable_view CASCADE;

CREATE TABLE base_table (
    id INT PRIMARY KEY,
    val TEXT
);

CREATE VIEW updatable_view AS
SELECT id, val FROM base_table;

-- Create a DO ALSO rule that triggers on INSERT
CREATE RULE insert_rule AS
    ON INSERT TO updatable_view
    DO ALSO
    INSERT INTO base_table (id, val) VALUES (NEW.id, 'rule_added');

-- Execution: Insert multiple rows with DEFAULT markers into the view.
-- The DO ALSO rule generates a product query. The new code path rewriteValuesRTEToNulls
-- should handle the DEFAULT markers in the multi-row VALUES list of the product query
-- by converting them to NULLs, preventing "cache lookup failed" errors.
INSERT INTO updatable_view (id, val)
VALUES (1, DEFAULT), (2, DEFAULT), (3, 'explicit');

-- Teardown
DROP TABLE IF EXISTS base_table CASCADE;
DROP VIEW IF EXISTS updatable_view CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS base_table2 CASCADE;
DROP VIEW IF EXISTS updatable_view2 CASCADE;

CREATE TABLE base_table2 (
    id INT PRIMARY KEY,
    val TEXT DEFAULT 'default_val'
);

CREATE VIEW updatable_view2 AS
SELECT id, val FROM base_table2;

-- Execution: Insert multiple rows with DEFAULT markers directly into the auto-updatable view.
-- This exercises the main rewriteValuesRTE path (without force_nulls) for multi-row VALUES.
INSERT INTO updatable_view2 (id, val)
VALUES (1, DEFAULT), (2, DEFAULT);

-- Teardown
DROP TABLE IF EXISTS base_table2 CASCADE;
DROP VIEW IF EXISTS updatable_view2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS base_table3 CASCADE;
DROP TABLE IF EXISTS log_table3 CASCADE;
DROP VIEW IF EXISTS updatable_view3 CASCADE;

CREATE TABLE base_table3 (
    id INT PRIMARY KEY,
    val TEXT
);

CREATE TABLE log_table3 (
    log_id INT,
    log_val TEXT
);

CREATE VIEW updatable_view3 AS
SELECT id, val FROM base_table3;

-- Create a DO ALSO rule that performs a SELECT INTO (non-INSERT product query)
-- Note: SELECT INTO in rules is tricky, so we use a simpler DO ALSO that might trigger
-- the rewrite path if the rule system generates a VALUES RTE.
-- A more robust test for "non-INSERT" product queries is hard to trigger directly with simple rules,
-- but we can test the DO ALSO path with a complex expression that might retain DEFAULTs.
CREATE RULE insert_rule3 AS
    ON INSERT TO updatable_view3
    DO ALSO
    INSERT INTO log_table3 (log_id, log_val) VALUES (NEW.id, NEW.val);

-- Execution: Insert with DEFAULTs. The DO ALSO rule creates a product query.
INSERT INTO updatable_view3 (id, val)
VALUES (1, DEFAULT), (2, DEFAULT);

-- Teardown
DROP TABLE IF EXISTS base_table3 CASCADE;
DROP TABLE IF EXISTS log_table3 CASCADE;
DROP VIEW IF EXISTS updatable_view3 CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS base_table4 CASCADE;
DROP VIEW IF EXISTS updatable_view4 CASCADE;

CREATE TABLE base_table4 (
    id INT PRIMARY KEY,
    val TEXT
);

CREATE VIEW updatable_view4 AS
SELECT id, val FROM base_table4;

CREATE RULE insert_rule4 AS
    ON INSERT TO updatable_view4
    DO ALSO
    INSERT INTO base_table4 (id, val) VALUES (NEW.id, 'rule_' || NEW.val);

-- Execution: Insert with a mix of DEFAULT, explicit, and NULL values.
INSERT INTO updatable_view4 (id, val)
VALUES (1, DEFAULT), (2, 'explicit'), (3, NULL), (4, DEFAULT);

-- Teardown
DROP TABLE IF EXISTS base_table4 CASCADE;
DROP VIEW IF EXISTS updatable_view4 CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS base_table5 CASCADE;
DROP VIEW IF EXISTS updatable_view5 CASCADE;

CREATE TABLE base_table5 (
    id INT PRIMARY KEY,
    val TEXT DEFAULT 'trigger_default'
);

CREATE VIEW updatable_view5 AS
SELECT id, val FROM base_table5;

-- Create an INSTEAD trigger to make it a rule-updatable view
CREATE OR REPLACE FUNCTION trigger_func5() RETURNS trigger AS $$
BEGIN
    INSERT INTO base_table5 (id, val) VALUES (NEW.id, NEW.val);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER insert_trigger5
    INSTEAD OF INSERT ON updatable_view5
    FOR EACH ROW EXECUTE FUNCTION trigger_func5();

-- Execution: Insert multiple rows with DEFAULT markers into the rule-updatable view.
-- This exercises the main rewriteValuesRTE path for rule-updatable views.
INSERT INTO updatable_view5 (id, val)
VALUES (1, DEFAULT), (2, DEFAULT);

-- Teardown
DROP TABLE IF EXISTS base_table5 CASCADE;
DROP VIEW IF EXISTS updatable_view5 CASCADE;

-- --- Test Case 6 ---
DROP VIEW IF EXISTS ma_120_view CASCADE;
DROP TABLE IF EXISTS ma_120_base CASCADE;
DROP TABLE IF EXISTS ma_120_log CASCADE;
CREATE TABLE ma_120_base (id int PRIMARY KEY, val text DEFAULT 'base_default');
CREATE TABLE ma_120_log (id int, val text);
CREATE VIEW ma_120_view AS SELECT id, val FROM ma_120_base;
CREATE RULE ma_120_also_insert AS
  ON INSERT TO ma_120_view
  DO ALSO
  INSERT INTO ma_120_log(id, val)
  VALUES (NEW.id, DEFAULT);
INSERT INTO ma_120_view(id, val)
VALUES (1, DEFAULT), (2, DEFAULT), (3, 'explicit');
SELECT * FROM ma_120_base ORDER BY id;
SELECT * FROM ma_120_log ORDER BY id;
DROP VIEW IF EXISTS ma_120_view CASCADE;
DROP TABLE IF EXISTS ma_120_base CASCADE;
DROP TABLE IF EXISTS ma_120_log CASCADE;

-- --- Test Case 7 ---
DROP VIEW IF EXISTS ma_120_view2 CASCADE;
DROP TABLE IF EXISTS ma_120_base2 CASCADE;
DROP TABLE IF EXISTS ma_120_log2 CASCADE;
CREATE TABLE ma_120_base2 (id int PRIMARY KEY, val text DEFAULT 'base_default');
CREATE TABLE ma_120_log2 (id int PRIMARY KEY, val text DEFAULT 'log_default');
INSERT INTO ma_120_log2 VALUES (1, 'old'), (2, 'old');
CREATE VIEW ma_120_view2 AS SELECT id, val FROM ma_120_base2;
CREATE RULE ma_120_also_update AS
  ON INSERT TO ma_120_view2
  DO ALSO
  UPDATE ma_120_log2 SET val = DEFAULT WHERE id = NEW.id;
INSERT INTO ma_120_view2(id, val)
VALUES (1, DEFAULT), (2, DEFAULT);
SELECT * FROM ma_120_base2 ORDER BY id;
SELECT * FROM ma_120_log2 ORDER BY id;
DROP VIEW IF EXISTS ma_120_view2 CASCADE;
DROP TABLE IF EXISTS ma_120_base2 CASCADE;
DROP TABLE IF EXISTS ma_120_log2 CASCADE;

