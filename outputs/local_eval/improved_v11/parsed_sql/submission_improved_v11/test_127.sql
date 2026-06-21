-- ===== Commit 127 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
CREATE TABLE parent_tbl (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);

CREATE TABLE child_no_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE parent_tbl ATTACH PARTITION child_no_conflict FOR VALUES FROM (1) TO (100);

CREATE TABLE child_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_conflict ADD CONSTRAINT my_fk_name CHECK (id > 0);
ALTER TABLE parent_tbl ATTACH PARTITION child_conflict FOR VALUES FROM (100) TO (200);

DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;
CREATE TABLE ref_tbl2 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl2 (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk1_name FOREIGN KEY (ref_id1) REFERENCES ref_tbl2(id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk2_name FOREIGN KEY (ref_id2) REFERENCES ref_tbl2(id);

CREATE TABLE child_multi_conflict (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
);
ALTER TABLE child_multi_conflict ADD CONSTRAINT fk1_name CHECK (id > 0);
ALTER TABLE parent_tbl2 ATTACH PARTITION child_multi_conflict FOR VALUES FROM (1) TO (100);

DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS parent_tbl_127 CASCADE;
DROP TABLE IF EXISTS ref_tbl_127 CASCADE;
CREATE TABLE ref_tbl_127 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl_127 (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);

-- Add FK constraint on parent
ALTER TABLE parent_tbl_127 ADD CONSTRAINT my_unique_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl_127(id);

-- Create a partition WITHOUT any constraint named "my_unique_fk_name"
-- This should trigger the else branch: fkconstraint->conname = pstrdup(NameStr(constrForm->conname))
CREATE TABLE child_no_conflict_127 (id INT PRIMARY KEY, ref_id INT);

-- Attach partition - no name conflict, so else branch should be taken
ALTER TABLE parent_tbl_127 ATTACH PARTITION child_no_conflict_127 FOR VALUES FROM (1) TO (100);

DROP TABLE IF EXISTS parent_tbl_127 CASCADE;
DROP TABLE IF EXISTS ref_tbl_127 CASCADE;

