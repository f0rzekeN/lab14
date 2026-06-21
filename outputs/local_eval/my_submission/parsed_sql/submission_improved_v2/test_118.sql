-- ===== Commit 118 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_t1_u118_0 (id INT);

-- === Main Test ===: Try to create a non-ON-SELECT rule named "_RETURN" on a regular table
CREATE RULE "_RETURN" AS ON INSERT TO test_t1_u118_0 DO INSTEAD NOTHING;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_t2_u118_1 (id INT);
CREATE VIEW test_v2 AS SELECT * FROM test_t2_u118_1;

-- === Main Test ===: Try to create a non-ON-SELECT rule named "_RETURN" on the view
CREATE RULE "_RETURN" AS ON INSERT TO test_v2 DO INSTEAD NOTHING;

-- === Cleanup ===

