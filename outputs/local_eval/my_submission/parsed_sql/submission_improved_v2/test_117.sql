-- ===== Commit 117 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE parent_multi1 (id1 INT PRIMARY KEY);
CREATE TABLE parent_multi2 (id2 INT PRIMARY KEY);
CREATE TABLE child_multi (id1 INT REFERENCES parent_multi1(id1), id2 INT REFERENCES parent_multi2(id2)) PARTITION BY LIST (id1);
CREATE TABLE child_multi_part1 PARTITION OF child_multi FOR VALUES IN (1);
INSERT INTO parent_multi1 VALUES (1);
INSERT INTO parent_multi2 VALUES (1);
INSERT INTO child_multi VALUES (1, 1);

-- === Main Test ===: Attach a new partition with multiple foreign keys
CREATE TABLE child_multi_part2 (id1 INT, id2 INT);
ALTER TABLE child_multi ATTACH PARTITION child_multi_part2 FOR VALUES IN (2);

-- === Cleanup ===

