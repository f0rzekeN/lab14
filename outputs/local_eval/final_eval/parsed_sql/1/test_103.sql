-- ===== Commit 103 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: partitioned table with unique index for REPLICA IDENTITY
DROP TABLE IF EXISTS repl_id_test CASCADE;

CREATE TABLE repl_id_test (a int NOT NULL, b text) PARTITION BY RANGE (a);
CREATE TABLE repl_id_test_p1 PARTITION OF repl_id_test FOR VALUES FROM (1) TO (100);
CREATE TABLE repl_id_test_p2 PARTITION OF repl_id_test FOR VALUES FROM (100) TO (200);

-- Create unique index on partitioned table (may not be immediately valid for all partitions)
CREATE UNIQUE INDEX repl_id_test_idx ON repl_id_test(a);

-- Set REPLICA IDENTITY using this index
ALTER TABLE repl_id_test REPLICA IDENTITY USING INDEX repl_id_test_idx;

-- Verify replica identity is set
SELECT relreplident FROM pg_class WHERE relname = 'repl_id_test';

-- Insert and verify
INSERT INTO repl_id_test VALUES (1, 'a'), (50, 'b'), (100, 'c');
SELECT * FROM repl_id_test ORDER BY a;

-- Teardown
DROP TABLE IF EXISTS repl_id_test CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS repl_multi CASCADE;

CREATE TABLE repl_multi (id int NOT NULL, val text NOT NULL, extra int) PARTITION BY HASH (id);
CREATE TABLE repl_multi_p0 PARTITION OF repl_multi FOR VALUES WITH (MODULUS 3, REMAINDER 0);
CREATE TABLE repl_multi_p1 PARTITION OF repl_multi FOR VALUES WITH (MODULUS 3, REMAINDER 1);
CREATE TABLE repl_multi_p2 PARTITION OF repl_multi FOR VALUES WITH (MODULUS 3, REMAINDER 2);

-- Create unique indexes
CREATE UNIQUE INDEX repl_multi_id_idx ON repl_multi(id);
CREATE UNIQUE INDEX repl_multi_id_val_idx ON repl_multi(id, val);

-- Set and change REPLICA IDENTITY
ALTER TABLE repl_multi REPLICA IDENTITY USING INDEX repl_multi_id_idx;
ALTER TABLE repl_multi REPLICA IDENTITY USING INDEX repl_multi_id_val_idx;
ALTER TABLE repl_multi REPLICA IDENTITY FULL;
ALTER TABLE repl_multi REPLICA IDENTITY DEFAULT;

INSERT INTO repl_multi SELECT g, 'v' || g, g * 10 FROM generate_series(1, 30) g;
SELECT * FROM repl_multi ORDER BY id LIMIT 10;

-- Teardown
DROP TABLE IF EXISTS repl_multi CASCADE;

