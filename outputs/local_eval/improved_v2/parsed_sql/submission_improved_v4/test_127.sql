-- ===== Commit 127 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_parent1 CASCADE;
DROP TABLE IF EXISTS test_child1 CASCADE;
DROP TABLE IF EXISTS test_ref1 CASCADE;

CREATE TABLE test_ref1 (id INT PRIMARY KEY);
CREATE TABLE test_parent1 (id INT PRIMARY KEY, ref_id INT REFERENCES test_ref1(id) CONSTRAINT parent_fk1);
CREATE TABLE test_child1 (id INT PRIMARY KEY, ref_id INT);

-- Execution: Attach partition. The constraint name 'parent_fk1' is not used on child1, so it should be reused directly.
ALTER TABLE test_parent1 ATTACH PARTITION test_child1 FOR VALUES FROM (1) TO (10);

-- Teardown
DROP TABLE IF EXISTS test_parent1 CASCADE;
DROP TABLE IF EXISTS test_child1 CASCADE;
DROP TABLE IF EXISTS test_ref1 CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_parent2 CASCADE;
DROP TABLE IF EXISTS test_child2 CASCADE;
DROP TABLE IF EXISTS test_ref2 CASCADE;

CREATE TABLE test_ref2 (id INT PRIMARY KEY);
CREATE TABLE test_parent2 (id INT PRIMARY KEY, ref_id INT REFERENCES test_ref2(id) CONSTRAINT parent_fk2);
CREATE TABLE test_child2 (id INT PRIMARY KEY, ref_id INT REFERENCES test_ref2(id) CONSTRAINT parent_fk2);

-- Execution: Attach partition. The constraint name 'parent_fk2' is already used on child2, so a new name must be generated.
ALTER TABLE test_parent2 ATTACH PARTITION test_child2 FOR VALUES FROM (1) TO (10);

-- Teardown
DROP TABLE IF EXISTS test_parent2 CASCADE;
DROP TABLE IF EXISTS test_child2 CASCADE;
DROP TABLE IF EXISTS test_ref2 CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_parent3 CASCADE;
DROP TABLE IF EXISTS test_child3 CASCADE;
DROP TABLE IF EXISTS test_ref3a CASCADE;
DROP TABLE IF EXISTS test_ref3b CASCADE;

CREATE TABLE test_ref3a (id INT PRIMARY KEY);
CREATE TABLE test_ref3b (id INT PRIMARY KEY);
CREATE TABLE test_parent3 (id INT PRIMARY KEY, ref_a INT REFERENCES test_ref3a(id) CONSTRAINT parent_fk3a, ref_b INT REFERENCES test_ref3b(id) CONSTRAINT parent_fk3b);
CREATE TABLE test_child3 (id INT PRIMARY KEY, ref_a INT, ref_b INT);

-- Execution: Attach partition. No name collisions, but tests the loop over multiple FKs.
ALTER TABLE test_parent3 ATTACH PARTITION test_child3 FOR VALUES FROM (1) TO (10);

-- Teardown
DROP TABLE IF EXISTS test_parent3 CASCADE;
DROP TABLE IF EXISTS test_child3 CASCADE;
DROP TABLE IF EXISTS test_ref3a CASCADE;
DROP TABLE IF EXISTS test_ref3b CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_parent4 CASCADE;
DROP TABLE IF EXISTS test_child4 CASCADE;
DROP TABLE IF EXISTS test_ref4a CASCADE;
DROP TABLE IF EXISTS test_ref4b CASCADE;

CREATE TABLE test_ref4a (id INT PRIMARY KEY);
CREATE TABLE test_ref4b (id INT PRIMARY KEY);
CREATE TABLE test_parent4 (id INT PRIMARY KEY, ref_a INT REFERENCES test_ref4a(id) CONSTRAINT parent_fk4a, ref_b INT REFERENCES test_ref4b(id) CONSTRAINT parent_fk4b);
CREATE TABLE test_child4 (id INT PRIMARY KEY, ref_a INT REFERENCES test_ref4a(id) CONSTRAINT parent_fk4a, ref_b INT);

-- Execution: Attach partition. 'parent_fk4a' collides, 'parent_fk4b' does not.
ALTER TABLE test_parent4 ATTACH PARTITION test_child4 FOR VALUES FROM (1) TO (10);

-- Teardown
DROP TABLE IF EXISTS test_parent4 CASCADE;
DROP TABLE IF EXISTS test_child4 CASCADE;
DROP TABLE IF EXISTS test_ref4a CASCADE;
DROP TABLE IF EXISTS test_ref4b CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_parent5 CASCADE;
DROP TABLE IF EXISTS test_child5 CASCADE;
DROP TABLE IF EXISTS test_ref5 CASCADE;

CREATE TABLE test_ref5 (id1 INT, id2 INT, PRIMARY KEY (id1, id2));
CREATE TABLE test_parent5 (id INT PRIMARY KEY, ref1 INT, ref2 INT, CONSTRAINT parent_fk5 FOREIGN KEY (ref1, ref2) REFERENCES test_ref5(id1, id2));
CREATE TABLE test_child5 (id INT PRIMARY KEY, ref1 INT, ref2 INT, CONSTRAINT parent_fk5 FOREIGN KEY (ref1, ref2) REFERENCES test_ref5(id1, id2));

-- Execution: Attach partition. Name collision on composite FK.
ALTER TABLE test_parent5 ATTACH PARTITION test_child5 FOR VALUES FROM (1) TO (10);

-- Teardown
DROP TABLE IF EXISTS test_parent5 CASCADE;
DROP TABLE IF EXISTS test_child5 CASCADE;
DROP TABLE IF EXISTS test_ref5 CASCADE;

-- --- Test Case 6 ---
-- Setup
DROP TABLE IF EXISTS suite_tablecmds_ref CASCADE;
DROP TABLE IF EXISTS suite_tablecmds_parent CASCADE;
DROP TABLE IF EXISTS suite_tablecmds_child CASCADE;

CREATE TABLE suite_tablecmds_ref (
    id int PRIMARY KEY
);

CREATE TABLE suite_tablecmds_parent (
    id int PRIMARY KEY,
    ref_id int
) PARTITION BY RANGE (id);

ALTER TABLE suite_tablecmds_parent ADD CONSTRAINT suite_tablecmds_fk_parent_ref
    FOREIGN KEY (ref_id) REFERENCES suite_tablecmds_ref(id);

CREATE TABLE suite_tablecmds_child (
    id int PRIMARY KEY,
    ref_id int
);

-- Create a conflicting constraint name of a different type (CHECK)
-- to force a name collision when CloneFkReferencing tries to add the FK.
ALTER TABLE suite_tablecmds_child ADD CONSTRAINT suite_tablecmds_fk_parent_ref CHECK (id > 0);

-- Execution: attach partition should trigger FK name conflict resolution
ALTER TABLE suite_tablecmds_parent ATTACH PARTITION suite_tablecmds_child
    FOR VALUES FROM (1) TO (100);

-- Teardown
DROP TABLE IF EXISTS suite_tablecmds_parent, suite_tablecmds_child, suite_tablecmds_ref CASCADE;

-- --- Test Case 7 ---
-- Setup
DROP TABLE IF EXISTS suite_tablecmds_droppart CASCADE;

CREATE TABLE suite_tablecmds_droppart (
    a int
) PARTITION BY RANGE (a);

CREATE TABLE suite_tablecmds_droppart_p1 PARTITION OF suite_tablecmds_droppart
    FOR VALUES FROM (1) TO (100);

CREATE TABLE suite_tablecmds_droppart_p2 PARTITION OF suite_tablecmds_droppart
    FOR VALUES FROM (100) TO (200);

CREATE INDEX suite_tablecmds_droppart_idx ON suite_tablecmds_droppart (a);

-- Execution: dropping the parent partitioned index
DROP INDEX suite_tablecmds_droppart_idx;

-- Teardown
DROP TABLE IF EXISTS suite_tablecmds_droppart CASCADE;

-- --- Test Case 8 ---
DROP TABLE IF EXISTS p1_127_child CASCADE;
DROP TABLE IF EXISTS p1_127_parent CASCADE;
DROP TABLE IF EXISTS p1_127_ref_good CASCADE;
DROP TABLE IF EXISTS p1_127_ref_other CASCADE;
CREATE TABLE p1_127_ref_good (id int PRIMARY KEY);
CREATE TABLE p1_127_ref_other (id int PRIMARY KEY);
CREATE TABLE p1_127_parent (id int, ref_id int) PARTITION BY RANGE (id);
ALTER TABLE p1_127_parent
  ADD CONSTRAINT p1_127_parent_ref_id_fkey
  FOREIGN KEY (ref_id) REFERENCES p1_127_ref_good(id);
CREATE TABLE p1_127_child (
  id int,
  ref_id int,
  CONSTRAINT p1_127_parent_ref_id_fkey
  FOREIGN KEY (ref_id) REFERENCES p1_127_ref_other(id)
);
ALTER TABLE p1_127_parent ATTACH PARTITION p1_127_child FOR VALUES FROM (0) TO (100);
DROP TABLE IF EXISTS p1_127_parent CASCADE;
DROP TABLE IF EXISTS p1_127_child CASCADE;
DROP TABLE IF EXISTS p1_127_ref_good CASCADE;
DROP TABLE IF EXISTS p1_127_ref_other CASCADE;

-- --- Test Case 9 ---
DROP TABLE IF EXISTS p1_127_action_child CASCADE;
DROP TABLE IF EXISTS p1_127_action_parent CASCADE;
DROP TABLE IF EXISTS p1_127_action_ref CASCADE;
CREATE TABLE p1_127_action_ref (id int PRIMARY KEY);
CREATE TABLE p1_127_action_parent (id int, ref_id int) PARTITION BY RANGE (id);
ALTER TABLE p1_127_action_parent
  ADD CONSTRAINT p1_127_action_ref_id_fkey
  FOREIGN KEY (ref_id) REFERENCES p1_127_action_ref(id)
  ON UPDATE CASCADE ON DELETE CASCADE;
CREATE TABLE p1_127_action_child (
  id int,
  ref_id int,
  CONSTRAINT p1_127_action_ref_id_fkey
  FOREIGN KEY (ref_id) REFERENCES p1_127_action_ref(id)
  ON UPDATE SET NULL
);
ALTER TABLE p1_127_action_parent ATTACH PARTITION p1_127_action_child FOR VALUES FROM (0) TO (100);
DROP TABLE IF EXISTS p1_127_action_parent CASCADE;
DROP TABLE IF EXISTS p1_127_action_child CASCADE;
DROP TABLE IF EXISTS p1_127_action_ref CASCADE;

-- --- Test Case 10 ---
DROP SCHEMA IF EXISTS p1_127_fkpart0 CASCADE;
CREATE SCHEMA p1_127_fkpart0;
CREATE TABLE p1_127_fkpart0.pkey (a int PRIMARY KEY);
CREATE TABLE p1_127_fkpart0.fk_part (a int) PARTITION BY LIST (a);
CREATE TABLE p1_127_fkpart0.fk_part_1 PARTITION OF p1_127_fkpart0.fk_part
  (FOREIGN KEY (a) REFERENCES p1_127_fkpart0.pkey) FOR VALUES IN (1);
CREATE TABLE p1_127_fkpart0.fk_part_23 PARTITION OF p1_127_fkpart0.fk_part
  (FOREIGN KEY (a) REFERENCES p1_127_fkpart0.pkey) FOR VALUES IN (2, 3)
  PARTITION BY LIST (a);
CREATE TABLE p1_127_fkpart0.fk_part_23_2 PARTITION OF p1_127_fkpart0.fk_part_23 FOR VALUES IN (2);
ALTER TABLE p1_127_fkpart0.fk_part ADD FOREIGN KEY (a) REFERENCES p1_127_fkpart0.pkey;
ALTER TABLE p1_127_fkpart0.fk_part_1 DROP CONSTRAINT fk_part_1_a_fkey;
ALTER TABLE p1_127_fkpart0.fk_part_23 DROP CONSTRAINT fk_part_23_a_fkey;
ALTER TABLE p1_127_fkpart0.fk_part_23_2 DROP CONSTRAINT fk_part_23_a_fkey;
DROP SCHEMA IF EXISTS p1_127_fkpart0 CASCADE;

