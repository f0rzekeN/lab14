-- ===== Commit 127 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Parent with FK, child partition already has FK with conflicting name
DROP TABLE IF EXISTS ref_tbl CASCADE;
DROP TABLE IF EXISTS parent_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
INSERT INTO ref_tbl VALUES (1), (2);

CREATE TABLE parent_tbl (id INT, ref_id INT REFERENCES ref_tbl(id)) PARTITION BY RANGE (id);

-- Create partition that already has a FK with conflicting name
CREATE TABLE child_part (id INT, ref_id INT REFERENCES ref_tbl(id));
ALTER TABLE parent_tbl ATTACH PARTITION child_part FOR VALUES FROM (1) TO (100);

-- Teardown
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;

-- --- Test Case 2 ---
-- Setup: Parent partitioned table with explicitly named FK CONSTRAINT
DROP TABLE IF EXISTS test_fk_ref CASCADE;
DROP TABLE IF EXISTS test_fk_parent CASCADE;
CREATE TABLE test_fk_ref (id INT PRIMARY KEY);
INSERT INTO test_fk_ref VALUES (1), (2), (3);
CREATE TABLE test_fk_parent (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
-- Explicitly name the FK constraint so we can predict its name
ALTER TABLE test_fk_parent ADD CONSTRAINT fk_explicit_name FOREIGN KEY (ref_id) REFERENCES test_fk_ref(id);
-- Create child table (not partition yet) with a constraint that has the SAME name as parent's FK
CREATE TABLE test_fk_child1 (id INT PRIMARY KEY, ref_id INT);
-- Add a CHECK constraint with the exact same name as parent's FK to trigger name conflict
ALTER TABLE test_fk_child1 ADD CONSTRAINT fk_explicit_name CHECK (ref_id IS NOT NULL OR ref_id IS NULL);
-- Execution: ATTACH PARTITION triggers CloneFkReferencing -> ConstraintNameIsUsed -> TRUE -> ChooseConstraintName
ALTER TABLE test_fk_parent ATTACH PARTITION test_fk_child1 FOR VALUES FROM (1) TO (100);
-- Teardown
DROP TABLE IF EXISTS test_fk_parent CASCADE;
DROP TABLE IF EXISTS test_fk_ref CASCADE;

-- --- Test Case 3 ---
-- tablecmds CloneFkReferencing: attach a partition that clones a FK
CREATE TABLE b127pk(id int PRIMARY KEY);
INSERT INTO b127pk VALUES (1),(2),(3);
CREATE TABLE b127p(a int, b int REFERENCES b127pk(id)) PARTITION BY RANGE(a);
CREATE TABLE b127p1 (a int, b int);
ALTER TABLE b127p ATTACH PARTITION b127p1 FOR VALUES FROM (0) TO (100);
INSERT INTO b127p VALUES (1,1);
DROP TABLE b127p1, b127p, b127pk;

