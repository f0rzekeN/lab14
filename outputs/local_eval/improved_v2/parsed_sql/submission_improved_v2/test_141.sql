-- ===== Commit 141 =====
-- Source:  - 

-- --- Test Case 1 ---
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

INSERT INTO ri_parent VALUES (10, 'parent1'), (20, 'parent2');
INSERT INTO ri_child VALUES (5, 10, 'child_p1'), (55, 20, 'child_p2');
UPDATE ri_parent SET p_id = 11 WHERE p_id = 10;
UPDATE ri_child SET c_id = 60 WHERE c_id = 5;
DELETE FROM ri_parent WHERE p_id = 20;

DROP TABLE ri_child CASCADE;
DROP TABLE ri_parent CASCADE;

