-- ===== Commit 144 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_startup_unlogged CASCADE;
CREATE UNLOGGED TABLE test_startup_unlogged (id INT PRIMARY KEY, val TEXT);

INSERT INTO test_startup_unlogged SELECT g, 'data_' || g FROM generate_series(1, 100) g;

CHECKPOINT;

UPDATE test_startup_unlogged SET val = 'updated' WHERE id <= 10;

SELECT count(*) FROM test_startup_unlogged;

DROP TABLE IF EXISTS test_wal_ops CASCADE;
CREATE TABLE test_wal_ops (id INT PRIMARY KEY, data TEXT);

INSERT INTO test_wal_ops VALUES (1, 'initial');
UPDATE test_wal_ops SET data = 'modified' WHERE id = 1;
DELETE FROM test_wal_ops WHERE id = 1;

CHECKPOINT;

DROP TABLE test_startup_unlogged CASCADE;
DROP TABLE test_wal_ops CASCADE;

