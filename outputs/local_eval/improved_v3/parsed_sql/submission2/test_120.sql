-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup for Path 1
DROP VIEW IF EXISTS test_view1 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
CREATE TABLE base_t1 (a INT, b INT);
CREATE VIEW test_view1 AS SELECT * FROM base_t1;

-- Path 1: Trigger rewriteValuesRTEToNulls (multi-row DO ALSO rule)
-- Using NEW references forces the rewriter to copy the original multi-row VALUES list
-- containing DEFAULT into the product query. This hits the new nullification function.
CREATE RULE test_rule1 AS ON INSERT TO test_view1 DO ALSO INSERT INTO base_t1 VALUES (NEW.a, NEW.b);
INSERT INTO test_view1 VALUES (1, 2), (DEFAULT, 3);

-- Setup for Path 2
DROP TABLE IF EXISTS base_t2 CASCADE;
CREATE TABLE base_t2 (x INT DEFAULT 42, y INT);

-- Path 2: Trigger rewriteValuesRTE and its inner Assert (Block 5)
-- Inserting into a REGULAR table makes isAutoUpdatableView = false,
-- forcing the execution flow into the else block where the new Assert resides.
INSERT INTO base_t2 VALUES (DEFAULT, 1), (2, DEFAULT);

-- Teardown
DROP VIEW IF EXISTS test_view1 CASCADE;
DROP TABLE IF EXISTS base_t1 CASCADE;
DROP TABLE IF EXISTS base_t2 CASCADE;

