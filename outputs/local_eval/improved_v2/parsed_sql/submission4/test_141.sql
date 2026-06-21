-- ===== Commit 141 =====
-- Source:  - 

-- --- Test Case 1 ---
SELECT 1;

-- --- Test Case 2 ---
-- Setup: partitioned table with foreign key relationships
DROP TABLE IF EXISTS ri_parent CASCADE;
DROP TABLE IF EXISTS ri_child CASCADE;

CREATE TABLE ri_parent (id int PRIMARY KEY, category int);
INSERT INTO ri_parent SELECT g, g % 5 FROM generate_series(1, 100) g;

CREATE TABLE ri_child (
    id int,
    parent_id int REFERENCES ri_parent(id),
    val text
) PARTITION BY RANGE (id);

CREATE TABLE ri_child_p1 PARTITION OF ri_child FOR VALUES FROM (1) TO (50);
CREATE TABLE ri_child_p2 PARTITION OF ri_child FOR VALUES FROM (50) TO (100);

-- Insert with FK check that goes through partition routing
INSERT INTO ri_child SELECT g, g, 'val_' || g FROM generate_series(1, 80) g;

-- Update that triggers partition routing with RI check
UPDATE ri_child SET val = 'updated_' || id WHERE id BETWEEN 40 AND 60;

-- Insert with NULL parent_id (exercises the isnull parameter path)
INSERT INTO ri_child VALUES (81, NULL, 'null_parent');
INSERT INTO ri_child VALUES (82, NULL, 'null_parent_2');

-- Copy operation (different path through ExecFindPartition)
COPY ri_child FROM STDIN WITH (FORMAT csv);
83,83,copy_val
84,NULL,copy_null
\.

SELECT count(*) FROM ri_child;

-- Teardown
DROP TABLE ri_child CASCADE;
DROP TABLE ri_parent CASCADE;

-- --- Test Case 3 ---
-- Setup: hash-partitioned table with FK
DROP TABLE IF EXISTS fk_ref_hash CASCADE;
DROP TABLE IF EXISTS fk_target CASCADE;

CREATE TABLE fk_target (code int PRIMARY KEY, name text);
INSERT INTO fk_target VALUES (1, 'one'), (2, 'two'), (3, 'three'), (4, 'four'), (5, 'five');

CREATE TABLE fk_ref_hash (
    id serial,
    code int REFERENCES fk_target(code),
    data text
) PARTITION BY HASH (id);

CREATE TABLE fk_ref_hash_p0 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 0);
CREATE TABLE fk_ref_hash_p1 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 1);
CREATE TABLE fk_ref_hash_p2 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 2);
CREATE TABLE fk_ref_hash_p3 PARTITION OF fk_ref_hash FOR VALUES WITH (MODULUS 4, REMAINDER 3);

-- Bulk insert with mix of NULL and non-NULL FK values
INSERT INTO fk_ref_hash (code, data)
SELECT
    CASE WHEN g % 7 = 0 THEN NULL ELSE (g % 5) + 1 END,
    'data_' || g
FROM generate_series(1, 100) g;

-- Update routing across partitions
UPDATE fk_ref_hash SET data = 'modified' WHERE code IS NULL;

-- Delete with FK consideration
DELETE FROM fk_ref_hash WHERE id > 90;

SELECT count(*), count(code) AS non_null_codes FROM fk_ref_hash;

-- Teardown
DROP TABLE fk_ref_hash CASCADE;
DROP TABLE fk_target CASCADE;

