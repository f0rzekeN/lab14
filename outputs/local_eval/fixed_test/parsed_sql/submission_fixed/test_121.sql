-- ===== Commit 121 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Clean existing tables
DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

-- 1. Create partitioned table with PK containing partition key, and self-referencing FK
CREATE TABLE test_self_fk (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk PRIMARY KEY (id),
    CONSTRAINT fk_self FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
) PARTITION BY RANGE (id);

-- 2. Create partitions to trigger constraint cloning
-- This invokes get_relation_idx_constraint_oid which now correctly ignores foreign key constraints
CREATE TABLE test_self_fk_p1 PARTITION OF test_self_fk FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_fk_p2 PARTITION OF test_self_fk FOR VALUES FROM (100) TO (200);

-- 3. Create a standalone partition with matching constraints to test manual ATTACH matching
CREATE TABLE test_self_fk_p3 (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk_p3 PRIMARY KEY (id),
    CONSTRAINT fk_self_p3 FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
);

-- This ATTACH statement triggers constraint verification and index matching paths
ALTER TABLE test_self_fk ATTACH PARTITION test_self_fk_p3 FOR VALUES FROM (200) TO (300);

-- 4. Detach partition to ensure clean teardown
ALTER TABLE test_self_fk DETACH PARTITION test_self_fk_p3;

-- Teardown
DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

