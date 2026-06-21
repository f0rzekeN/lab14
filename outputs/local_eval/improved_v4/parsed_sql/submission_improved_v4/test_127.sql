-- ===== Commit 127 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
CREATE TABLE ref_tbl (id INT PRIMARY KEY);
CREATE TABLE parent_tbl (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);

-- Create child with conflicting constraint name
CREATE TABLE child_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_conflict ADD CONSTRAINT my_fk_name FOREIGN KEY (ref_id) REFERENCES ref_tbl(id);
-- This should trigger ChooseConstraintName since my_fk_name already exists
ALTER TABLE parent_tbl ATTACH PARTITION child_conflict FOR VALUES FROM (1) TO (100);

-- Test with multiple foreign keys
DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;
CREATE TABLE ref_tbl2 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl2 (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk_parent_1 FOREIGN KEY (ref_id1) REFERENCES ref_tbl2(id);
ALTER TABLE parent_tbl2 ADD CONSTRAINT fk_parent_2 FOREIGN KEY (ref_id2) REFERENCES ref_tbl2(id);

CREATE TABLE child_multi_fk (
    id INT PRIMARY KEY,
    ref_id1 INT,
    ref_id2 INT
);
-- Create constraints with same names as parent
ALTER TABLE child_multi_fk ADD CONSTRAINT fk_parent_1 FOREIGN KEY (ref_id1) REFERENCES ref_tbl2(id);
ALTER TABLE child_multi_fk ADD CONSTRAINT fk_parent_2 FOREIGN KEY (ref_id2) REFERENCES ref_tbl2(id);

-- Attachment should resolve naming conflicts
ALTER TABLE parent_tbl2 ATTACH PARTITION child_multi_fk FOR VALUES FROM (1) TO (100);

-- Test no conflict scenario (pstrdup path)
DROP TABLE IF EXISTS parent_tbl3 CASCADE;
DROP TABLE IF EXISTS ref_tbl3 CASCADE;
CREATE TABLE ref_tbl3 (id INT PRIMARY KEY);
CREATE TABLE parent_tbl3 (id INT PRIMARY KEY, ref_id INT) PARTITION BY RANGE (id);
ALTER TABLE parent_tbl3 ADD CONSTRAINT parent_fk FOREIGN KEY (ref_id) REFERENCES ref_tbl3(id);

CREATE TABLE child_no_conflict (id INT PRIMARY KEY, ref_id INT);
ALTER TABLE child_no_conflict ADD CONSTRAINT child_fk FOREIGN KEY (ref_id) REFERENCES ref_tbl3(id);
-- No conflict, should use pstrdup path
ALTER TABLE parent_tbl3 ATTACH PARTITION child_no_conflict FOR VALUES FROM (1) TO (100);

DROP TABLE IF EXISTS parent_tbl CASCADE;
DROP TABLE IF EXISTS ref_tbl CASCADE;
DROP TABLE IF EXISTS parent_tbl2 CASCADE;
DROP TABLE IF EXISTS ref_tbl2 CASCADE;
DROP TABLE IF EXISTS parent_tbl3 CASCADE;
DROP TABLE IF EXISTS ref_tbl3 CASCADE;

