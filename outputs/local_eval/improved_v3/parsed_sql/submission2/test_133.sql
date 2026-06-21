-- ===== Commit 133 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: create complex dependency graph
DROP TABLE IF EXISTS oid_grandchild CASCADE;
DROP TABLE IF EXISTS oid_child1 CASCADE;
DROP TABLE IF EXISTS oid_child2 CASCADE;
DROP TABLE IF EXISTS oid_base CASCADE;
DROP TYPE IF EXISTS oid_composite_type CASCADE;
DROP FUNCTION IF EXISTS oid_func_multi() CASCADE;

-- Create base tables
CREATE TABLE oid_base (id int PRIMARY KEY, val text);
CREATE TABLE oid_child1 (id int PRIMARY KEY REFERENCES oid_base(id), extra int);
CREATE TABLE oid_child2 (id int PRIMARY KEY REFERENCES oid_base(id), data text);
CREATE TABLE oid_grandchild (
    c1_id int REFERENCES oid_child1(id),
    c2_id int REFERENCES oid_child2(id),
    PRIMARY KEY (c1_id, c2_id)
);

-- Create composite type and function (more OID tracking)
CREATE TYPE oid_composite_type AS (a int, b text);
CREATE FUNCTION oid_func_multi() RETURNS SETOF oid_base AS $$
    SELECT * FROM oid_base;
$$ LANGUAGE SQL;

-- Insert data and run queries that touch all objects
INSERT INTO oid_base SELECT g, 'v' || g FROM generate_series(1, 20) g;
INSERT INTO oid_child1 SELECT g, g*10 FROM generate_series(1, 10) g;
INSERT INTO oid_child2 SELECT g, 'd' || g FROM generate_series(1, 10) g;
INSERT INTO oid_grandchild SELECT g, g FROM generate_series(1, 5) g;

-- Query that references all objects (builds OID lists)
SELECT b.id, c1.extra, c2.data
FROM oid_base b
JOIN oid_child1 c1 ON b.id = c1.id
JOIN oid_child2 c2 ON b.id = c2.id
JOIN oid_grandchild gc ON c1.id = gc.c1_id AND c2.id = gc.c2_id;

SELECT * FROM oid_func_multi();

-- Teardown
DROP TABLE IF EXISTS oid_grandchild CASCADE;
DROP TABLE IF EXISTS oid_child1 CASCADE;
DROP TABLE IF EXISTS oid_child2 CASCADE;
DROP TABLE IF EXISTS oid_base CASCADE;
DROP TYPE IF EXISTS oid_composite_type CASCADE;
DROP FUNCTION IF EXISTS oid_func_multi() CASCADE;

