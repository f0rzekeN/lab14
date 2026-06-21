-- ===== Commit 133 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: create objects that require OID list building during catalog operations
DROP SCHEMA IF EXISTS test_oid_schema CASCADE;
CREATE SCHEMA test_oid_schema;

-- Create multiple tables with cross-references (builds OID dependency lists)
CREATE TABLE test_oid_schema.t1 (id int PRIMARY KEY);
CREATE TABLE test_oid_schema.t2 (id int PRIMARY KEY REFERENCES test_oid_schema.t1(id));
CREATE TABLE test_oid_schema.t3 (id int PRIMARY KEY REFERENCES test_oid_schema.t2(id));
CREATE TABLE test_oid_schema.t4 (id int PRIMARY KEY REFERENCES test_oid_schema.t3(id));
CREATE TABLE test_oid_schema.t5 (id int PRIMARY KEY REFERENCES test_oid_schema.t4(id));

-- Create indexes (OID list building for index creation)
CREATE INDEX ON test_oid_schema.t1(id);
CREATE INDEX ON test_oid_schema.t2(id);
CREATE INDEX ON test_oid_schema.t3(id);

-- Query system catalogs (triggers OID list operations during catalog scans)
SELECT c.oid, c.relname, d.refobjid
FROM pg_class c
JOIN pg_depend d ON c.oid = d.objid
WHERE c.relnamespace = 'test_oid_schema'::regnamespace
ORDER BY c.oid;

-- Multi-object operations (builds OID lists for permission checks)
GRANT SELECT ON ALL TABLES IN SCHEMA test_oid_schema TO PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA test_oid_schema FROM PUBLIC;

-- Trigger lappend_oid through list_member_oid calls
SELECT pg_get_constraintdef(oid) FROM pg_constraint
WHERE connamespace = 'test_oid_schema'::regnamespace;

-- Teardown
DROP SCHEMA test_oid_schema CASCADE;

-- --- Test Case 2 ---
-- Setup: create complex dependency graph
DROP TABLE IF EXISTS oid_base CASCADE;
DROP TABLE IF EXISTS oid_child1 CASCADE;
DROP TABLE IF EXISTS oid_child2 CASCADE;
DROP TABLE IF EXISTS oid_grandchild CASCADE;
DROP TYPE IF EXISTS oid_composite_type CASCADE;
DROP FUNCTION IF EXISTS oid_func_multi();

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
DROP FUNCTION oid_func_multi();
DROP TYPE oid_composite_type;
DROP TABLE oid_grandchild CASCADE;
DROP TABLE oid_child2 CASCADE;
DROP TABLE oid_child1 CASCADE;
DROP TABLE oid_base CASCADE;

