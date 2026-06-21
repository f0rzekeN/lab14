-- ===== Commit 117 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS parent_t1 CASCADE;
DROP TABLE IF EXISTS child_t1 CASCADE;
CREATE TABLE parent_t1 (id INT PRIMARY KEY);
CREATE TABLE child_t1 (id INT REFERENCES parent_t1(id)) PARTITION BY LIST (id);
CREATE TABLE child_t1_part1 PARTITION OF child_t1 FOR VALUES IN (1);
INSERT INTO parent_t1 VALUES (1);
INSERT INTO child_t1 VALUES (1);

-- Execution: Attach a new partition that will trigger CloneFkReferenced
CREATE TABLE child_t1_part2 (id INT);
ALTER TABLE child_t1 ATTACH PARTITION child_t1_part2 FOR VALUES IN (2);

-- Teardown
DROP TABLE IF EXISTS parent_t1 CASCADE;
DROP TABLE IF EXISTS child_t1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS parent_ref CASCADE;
DROP TABLE IF EXISTS child_ref CASCADE;
CREATE TABLE parent_ref (id INT PRIMARY KEY);
CREATE TABLE child_ref (id INT REFERENCES parent_ref(id)) PARTITION BY LIST (id);
CREATE TABLE child_ref_part1 PARTITION OF child_ref FOR VALUES IN (1);
INSERT INTO parent_ref VALUES (1);
INSERT INTO child_ref VALUES (1);

-- Execution: Attach a partition that will trigger CloneFkReferencing
CREATE TABLE child_ref_part2 (id INT);
ALTER TABLE child_ref ATTACH PARTITION child_ref_part2 FOR VALUES IN (2);

-- Teardown
DROP TABLE IF EXISTS parent_ref CASCADE;
DROP TABLE IF EXISTS child_ref CASCADE;

