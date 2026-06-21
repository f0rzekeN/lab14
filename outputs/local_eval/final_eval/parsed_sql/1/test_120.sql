-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP VIEW IF EXISTS test_view1 CASCADE;
CREATE TABLE base_t1 (a INT, b INT);
CREATE VIEW test_view1 AS SELECT * FROM base_t1;
CREATE RULE test_rule1 AS ON INSERT TO test_view1 DO ALSO INSERT INTO base_t1 VALUES (DEFAULT, DEFAULT);
-- Execution: Insert a multi-row VALUES list into the view, triggering the DO ALSO rule
INSERT INTO test_view1 VALUES (1, 2), (DEFAULT, 3);
-- Teardown
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP VIEW IF EXISTS test_view1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS base_t2 CASCADE;
DROP VIEW IF EXISTS test_view2 CASCADE;
CREATE TABLE base_t2 (x INT DEFAULT 10, y INT);
CREATE VIEW test_view2 AS SELECT * FROM base_t2;
-- Execution: Insert multi-row VALUES with DEFAULT into the auto-updatable view
INSERT INTO test_view2 VALUES (DEFAULT, 1), (2, DEFAULT);
-- Teardown
DROP TABLE IF EXISTS base_t2 CASCADE;
DROP VIEW IF EXISTS test_view2 CASCADE;

