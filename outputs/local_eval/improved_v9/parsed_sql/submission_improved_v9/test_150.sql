-- ===== Commit 150 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS pt_normal CASCADE;
CREATE TABLE pt_normal (a int, b text) PARTITION BY RANGE (a);
CREATE TABLE pt_normal_p1 PARTITION OF pt_normal FOR VALUES FROM (1) TO (100);

ALTER TABLE pt_normal ALTER COLUMN b TYPE varchar(100);

DROP TABLE IF EXISTS pt_normal CASCADE;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

CREATE TABLE pt_dep_parent (id int, val text) PARTITION BY RANGE (id);
CREATE TABLE pt_dep_child (x pt_dep_parent);

ALTER TABLE pt_dep_parent ALTER COLUMN val TYPE varchar(100);

DROP TABLE IF EXISTS pt_dep_child CASCADE;
DROP TABLE IF EXISTS pt_dep_parent CASCADE;

