-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE base_t5 (a INT, b INT);
CREATE TABLE other_t5 (x INT, y INT);
CREATE VIEW test_view5 AS SELECT * FROM base_t5;
CREATE RULE test_rule5 AS ON INSERT TO test_view5 DO ALSO INSERT INTO other_t5 VALUES (DEFAULT, DEFAULT);
-- === Main Test ===: Insert a multi-row VALUES list into the view, triggering the DO ALSO rule
INSERT INTO test_view5 VALUES (1, 2), (DEFAULT, 3);
-- === Cleanup ===

-- --- Test Case 2 ---
CREATE TABLE t120_assert (id int, val int DEFAULT 7);
CREATE VIEW v120_assert AS SELECT id, val FROM t120_assert;
INSERT INTO v120_assert (id, val) VALUES (1, DEFAULT), (2, 20), (3, DEFAULT);

