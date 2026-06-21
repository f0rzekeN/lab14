-- ===== Commit 127 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create referenced table and a partitioned parent table with an explicitly named FK
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
CREATE TABLE parent_tbl (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);

-- Execution 1: No name conflict. Child has no constraints.
-- This hits the 'else' branch: fkconstraint->conname = pstrdup(NameStr(constrForm->conname));
CREATE TABLE child_no_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE parent_tbl ATTACH PARTITION child_no_conflict FOR VALUES FROM (1) TO (100);

-- Execution 2: Name conflict. Child has a CHECK constraint with the exact same name.
-- This hits the 'if' branch: ChooseConstraintName(...) is called after fk_attrs is populated.
CREATE TABLE child_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_conflict ADD CONSTRAINT my_fk_name CHECK (id > 0);
ALTER TABLE parent_tbl ATTACH PARTITION child_conflict FOR VALUES FROM (100) TO (200);

-- Teardown
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;

