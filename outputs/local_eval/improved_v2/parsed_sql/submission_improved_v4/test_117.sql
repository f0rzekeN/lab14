-- ===== Commit 117 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_ref_table CASCADE;
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_child CASCADE;

CREATE TABLE test_ref_table (id INT PRIMARY KEY);
INSERT INTO test_ref_table VALUES (1);

CREATE TABLE test_parent (id INT, ref_id INT REFERENCES test_ref_table(id)) PARTITION BY LIST (id);
CREATE TABLE test_child (id INT, ref_id INT REFERENCES test_ref_table(id));
INSERT INTO test_child VALUES (1, 1);

-- Execution: Attach partition, triggering CloneFkReferenced
ALTER TABLE test_parent ATTACH PARTITION test_child FOR VALUES IN (1);

-- Teardown
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_ref_table CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_referrer CASCADE;
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_child CASCADE;

CREATE TABLE test_parent (id INT PRIMARY KEY) PARTITION BY LIST (id);
CREATE TABLE test_child (id INT PRIMARY KEY);
INSERT INTO test_child VALUES (1);

CREATE TABLE test_referrer (id INT, parent_id INT REFERENCES test_child(id));
INSERT INTO test_referrer VALUES (1, 1);

-- Execution: Attach partition, triggering CloneFkReferencing
ALTER TABLE test_parent ATTACH PARTITION test_child FOR VALUES IN (1);

-- Teardown
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_referrer CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_ref_table CASCADE;
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_child CASCADE;

CREATE TABLE test_ref_table (id1 INT, id2 INT, PRIMARY KEY (id1, id2));
INSERT INTO test_ref_table VALUES (1, 1);

CREATE TABLE test_parent (id INT, ref_id1 INT, ref_id2 INT, FOREIGN KEY (ref_id1, ref_id2) REFERENCES test_ref_table(id1, id2)) PARTITION BY LIST (id);
CREATE TABLE test_child (id INT, ref_id1 INT, ref_id2 INT, FOREIGN KEY (ref_id1, ref_id2) REFERENCES test_ref_table(id1, id2));
INSERT INTO test_child VALUES (1, 1, 1);

-- Execution: Attach partition
ALTER TABLE test_parent ATTACH PARTITION test_child FOR VALUES IN (1);

-- Teardown
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_ref_table CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_ref_table CASCADE;
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_child CASCADE;

CREATE TABLE test_ref_table (id INT PRIMARY KEY);
INSERT INTO test_ref_table VALUES (1);

CREATE TABLE test_parent (id INT, ref_id INT REFERENCES test_ref_table(id) DEFERRABLE INITIALLY DEFERRED) PARTITION BY LIST (id);
CREATE TABLE test_child (id INT, ref_id INT REFERENCES test_ref_table(id) DEFERRABLE INITIALLY DEFERRED);
INSERT INTO test_child VALUES (1, 1);

-- Execution: Attach partition
ALTER TABLE test_parent ATTACH PARTITION test_child FOR VALUES IN (1);

-- Teardown
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_ref_table CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_ref_table CASCADE;
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_child CASCADE;

CREATE TABLE test_ref_table (id INT PRIMARY KEY);
INSERT INTO test_ref_table VALUES (1);

CREATE TABLE test_parent (id INT, ref_id INT REFERENCES test_ref_table(id)) PARTITION BY LIST (id);
CREATE TABLE test_child (id INT, ref_id INT REFERENCES test_ref_table(id));
INSERT INTO test_child VALUES (1, 1);

-- First attach
ALTER TABLE test_parent ATTACH PARTITION test_child FOR VALUES IN (1);

-- Execution: Detach partition, triggering the new code in ATExecDetachPartition
ALTER TABLE test_parent DETACH PARTITION test_child;

-- Teardown
DROP TABLE IF EXISTS test_parent CASCADE;
DROP TABLE IF EXISTS test_child CASCADE;
DROP TABLE IF EXISTS test_ref_table CASCADE;

