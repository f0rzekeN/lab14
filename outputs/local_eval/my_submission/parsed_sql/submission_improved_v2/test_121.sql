-- ===== Commit 121 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===: Partitioned table with self-referencing FK, triggers contype != CONSTRAINT_PRIMARY/UNIQUE/EXCLUSION -> continue
CREATE TABLE test_self_fk (id INT PRIMARY KEY, parent_id INT REFERENCES test_self_fk(id)) PARTITION BY RANGE (id);

-- === Main Test ===: Attach partition triggers CloneFkReferencing -> get_relation_idx_constraint_oid
CREATE TABLE test_self_fk_p1 PARTITION OF test_self_fk FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_fk_p2 PARTITION OF test_self_fk FOR VALUES FROM (100) TO (200);

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE ref_table (id INT PRIMARY KEY);
INSERT INTO ref_table VALUES (1), (2), (3);

CREATE TABLE part_parent (id INT PRIMARY KEY, parent_id INT, status TEXT) PARTITION BY RANGE (id);
ALTER TABLE part_parent ADD CONSTRAINT fk_ref FOREIGN KEY (parent_id) REFERENCES ref_table(id);
ALTER TABLE part_parent ADD CONSTRAINT chk_status CHECK (status IN ('active', 'inactive'));

CREATE TABLE part_p1 PARTITION OF part_parent FOR VALUES FROM (1) TO (100);
INSERT INTO part_p1 VALUES (1, 1, 'active');

-- Create detached partition with matching constraints
CREATE TABLE part_p2 (id INT PRIMARY KEY, parent_id INT, status TEXT);
ALTER TABLE part_p2 ADD CONSTRAINT fk_ref FOREIGN KEY (parent_id) REFERENCES ref_table(id);
ALTER TABLE part_p2 ADD CONSTRAINT chk_status CHECK (status IN ('active', 'inactive'));

-- ATTACH triggers get_relation_idx_constraint_oid
ALTER TABLE part_parent ATTACH PARTITION part_p2 FOR VALUES FROM (100) TO (200);
SELECT * FROM part_parent;

-- DETACH also triggers
ALTER TABLE part_parent DETACH PARTITION part_p2;

-- === Cleanup ===

