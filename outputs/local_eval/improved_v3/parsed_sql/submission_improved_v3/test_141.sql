-- ===== Commit 141 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: parent table and partitioned child table with Foreign Key constraints
DROP TABLE IF EXISTS ri_child CASCADE;
DROP TABLE IF EXISTS ri_parent CASCADE;

CREATE TABLE ri_parent (
    p_id int PRIMARY KEY,
    info text
);

CREATE TABLE ri_child (
    c_id int,
    p_id int REFERENCES ri_parent(p_id) ON UPDATE CASCADE ON DELETE CASCADE,
    val text
) PARTITION BY RANGE (c_id);

CREATE TABLE ri_child_p1 PARTITION OF ri_child FOR VALUES FROM (1) TO (50);
CREATE TABLE ri_child_p2 PARTITION OF ri_child FOR VALUES FROM (50) TO (100);

-- 1. Insert parent data
INSERT INTO ri_parent VALUES (10, 'parent1'), (20, 'parent2');

-- 2. Insert child data (Triggers execPartition.c routing AND ri_triggers.c FK constraint validation)
INSERT INTO ri_child VALUES (5, 10, 'child_p1'), (55, 20, 'child_p2');

-- 3. Update parent key (Triggers RI cascade update trigger in ri_triggers.c)
UPDATE ri_parent SET p_id = 11 WHERE p_id = 10;

-- 4. Update child partition key (Triggers partition routing across partitions)
UPDATE ri_child SET c_id = 60 WHERE c_id = 5;

-- 5. Delete parent key (Triggers RI cascade delete trigger in ri_triggers.c)
DELETE FROM ri_parent WHERE p_id = 20;

-- Teardown
DROP TABLE ri_child CASCADE;
DROP TABLE ri_parent CASCADE;

