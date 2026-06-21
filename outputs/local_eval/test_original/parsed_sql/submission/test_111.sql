-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_concurrent_update CASCADE;
CREATE TABLE test_concurrent_update (
    id INT PRIMARY KEY,
    value1 INT,
    value2 INT,
    value3 INT
);

INSERT INTO test_concurrent_update VALUES
    (1, 10, 20, 30),
    (2, 40, 50, 60),
    (3, 70, 80, 90);

BEGIN;
SELECT * FROM test_concurrent_update WHERE id = 1 FOR UPDATE;
UPDATE test_concurrent_update SET value1 = 100 WHERE id = 1;
COMMIT;

BEGIN;
UPDATE test_concurrent_update SET value2 = 200 WHERE id = 1;
COMMIT;

SELECT * FROM test_concurrent_update WHERE id = 1;
DROP TABLE test_concurrent_update CASCADE;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS test_mixed_locks CASCADE;
CREATE TABLE test_mixed_locks (
    id SERIAL PRIMARY KEY,
    data TEXT,
    status VARCHAR(20)
);

INSERT INTO test_mixed_locks (data, status)
SELECT 'data_' || i, 'ACTIVE' FROM generate_series(1, 50) i;

SELECT * FROM test_mixed_locks WHERE id <= 10 FOR SHARE;
UPDATE test_mixed_locks SET status = 'UPDATED' WHERE id <= 10;
SELECT * FROM test_mixed_locks WHERE id BETWEEN 5 AND 15 FOR UPDATE;

SELECT COUNT(*) FROM test_mixed_locks WHERE status = 'UPDATED';
DROP TABLE test_mixed_locks CASCADE;

-- --- Test Case 3 ---
DROP TABLE IF EXISTS test_table_locks CASCADE;
DROP TABLE IF EXISTS test_ref_table CASCADE;

CREATE TABLE test_ref_table (
    ref_id INT PRIMARY KEY,
    ref_data TEXT
);

CREATE TABLE test_table_locks (
    id INT REFERENCES test_ref_table(ref_id),
    value TEXT
);

INSERT INTO test_ref_table VALUES (1, 'ref1'), (2, 'ref2'), (3, 'ref3');
INSERT INTO test_table_locks VALUES (1, 'val1'), (2, 'val2');

LOCK TABLE test_ref_table IN SHARE MODE;
SELECT * FROM test_ref_table FOR SHARE;
UPDATE test_ref_table SET ref_data = 'updated' WHERE ref_id = 1;

SELECT * FROM test_ref_table;
DROP TABLE test_table_locks CASCADE;
DROP TABLE test_ref_table CASCADE;

-- --- Test Case 4 ---
DROP TABLE IF EXISTS test_fk_parent CASCADE;
DROP TABLE IF EXISTS test_fk_child1 CASCADE;
DROP TABLE IF EXISTS test_fk_child2 CASCADE;

CREATE TABLE test_fk_parent (
    parent_id INT PRIMARY KEY,
    parent_data TEXT
);

CREATE TABLE test_fk_child1 (
    child_id INT PRIMARY KEY,
    parent_id INT REFERENCES test_fk_parent(parent_id),
    child_data TEXT
);

CREATE TABLE test_fk_child2 (
    child_id INT PRIMARY KEY,
    parent_id INT REFERENCES test_fk_parent(parent_id),
    child_data TEXT
);

INSERT INTO test_fk_parent VALUES (1, 'p1'), (2, 'p2'), (3, 'p3');
INSERT INTO test_fk_child1 VALUES (1, 1, 'c1'), (2, 1, 'c2');
INSERT INTO test_fk_child2 VALUES (1, 1, 'c1'), (2, 2, 'c2');

BEGIN;
DELETE FROM test_fk_parent WHERE parent_id = 1;
ROLLBACK;

BEGIN;
UPDATE test_fk_parent SET parent_id = 10 WHERE parent_id = 1;
ROLLBACK;

SELECT COUNT(*) FROM test_fk_parent;
DROP TABLE test_fk_child1 CASCADE;
DROP TABLE test_fk_child2 CASCADE;
DROP TABLE test_fk_parent CASCADE;

-- --- Test Case 5 ---
DROP TABLE IF EXISTS test_multi_xact CASCADE;
CREATE TABLE test_multi_xact (
    id INT,
    segment1 INT,
    segment2 INT,
    segment3 INT,
    PRIMARY KEY (id)
);

INSERT INTO test_multi_xact
SELECT i, i*10, i*100, i*1000 FROM generate_series(1, 30) i;

BEGIN;
SELECT * FROM test_multi_xact WHERE id BETWEEN 5 AND 10 FOR UPDATE;
UPDATE test_multi_xact SET segment1 = segment1 + 1 WHERE id BETWEEN 5 AND 10;
COMMIT;

BEGIN;
SELECT * FROM test_multi_xact WHERE id BETWEEN 8 AND 15 FOR UPDATE;
UPDATE test_multi_xact SET segment2 = segment2 + 1 WHERE id BETWEEN 8 AND 15;
COMMIT;

BEGIN;
SELECT * FROM test_multi_xact WHERE id IN (7, 9, 12, 14) FOR UPDATE;
UPDATE test_multi_xact SET segment3 = segment3 + 1 WHERE id IN (7, 9, 12, 14);
COMMIT;

SELECT * FROM test_multi_xact WHERE id BETWEEN 5 AND 15 ORDER BY id;
DROP TABLE test_multi_xact CASCADE;

-- --- Test Case 6 ---
DROP TABLE IF EXISTS test_lock_strength CASCADE;
CREATE TABLE test_lock_strength (
    id SERIAL PRIMARY KEY,
    data TEXT,
    timestamp_col TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO test_lock_strength (data)
SELECT 'lock_test_' || i FROM generate_series(1, 40) i;

BEGIN;
LOCK TABLE test_lock_strength IN ACCESS EXCLUSIVE MODE;
TRUNCATE test_lock_strength;
INSERT INTO test_lock_strength (data) SELECT 'new_' || i FROM generate_series(1, 20) i;
COMMIT;

SELECT COUNT(*) FROM test_lock_strength;
DROP TABLE test_lock_strength CASCADE;

-- --- Test Case 7 ---
DROP TABLE IF EXISTS test_index_locks CASCADE;
CREATE TABLE test_index_locks (
    id SERIAL PRIMARY KEY,
    category VARCHAR(50),
    value INT,
    status VARCHAR(20)
);

CREATE INDEX idx_category ON test_index_locks(category);
CREATE INDEX idx_status ON test_index_locks(status);
CREATE INDEX idx_value ON test_index_locks(value);

INSERT INTO test_index_locks (category, value, status)
SELECT
    'cat' || (i % 5),
    i,
    'ACTIVE'
FROM generate_series(1, 60) i;

BEGIN;
SELECT * FROM test_index_locks WHERE category = 'cat0' FOR UPDATE;
UPDATE test_index_locks SET status = 'LOCKED1' WHERE category = 'cat0';
COMMIT;

BEGIN;
SELECT * FROM test_index_locks WHERE status = 'ACTIVE' AND category = 'cat0' FOR UPDATE;
UPDATE test_index_locks SET value = value * 2 WHERE status = 'ACTIVE' AND category = 'cat0';
COMMIT;

SELECT category, COUNT(*) FROM test_index_locks GROUP BY category ORDER BY category;
DROP TABLE test_index_locks CASCADE;

-- --- Test Case 8 ---
DROP TABLE IF EXISTS test_upsert_locks CASCADE;
CREATE TABLE test_upsert_locks (
    id INT PRIMARY KEY,
    counter INT,
    last_updated TIMESTAMP
);

INSERT INTO test_upsert_locks VALUES (1, 0, NOW()), (2, 0, NOW()), (3, 0, NOW());

BEGIN;
INSERT INTO test_upsert_locks (id, counter, last_updated)
VALUES (1, 1, NOW())
ON CONFLICT (id) DO UPDATE
SET counter = test_upsert_locks.counter + 1, last_updated = NOW();
COMMIT;

BEGIN;
INSERT INTO test_upsert_locks (id, counter, last_updated)
VALUES (1, 100, NOW())
ON CONFLICT (id) DO UPDATE
SET counter = test_upsert_locks.counter + 10, last_updated = NOW();
COMMIT;

SELECT * FROM test_upsert_locks;
DROP TABLE test_upsert_locks CASCADE;

-- --- Test Case 9 ---
DROP TABLE IF EXISTS test_parent_table CASCADE;
DROP TABLE IF EXISTS test_child_table CASCADE;

CREATE TABLE test_parent_table (
    id INT,
    parent_data TEXT
);

CREATE TABLE test_child_table (
    child_id INT,
    child_data TEXT,
    PRIMARY KEY (child_id)
) INHERITS (test_parent_table);

INSERT INTO test_parent_table VALUES (1, 'p1'), (2, 'p2');
INSERT INTO test_child_table VALUES (1, 'c1'), (2, 'c2');

BEGIN;
SELECT * FROM test_parent_table WHERE id = 1 FOR UPDATE;
UPDATE test_parent_table SET parent_data = 'updated' WHERE id = 1;
COMMIT;

BEGIN;
SELECT * FROM test_child_table WHERE child_id = 1 FOR UPDATE;
UPDATE test_child_table SET child_data = 'updated' WHERE child_id = 1;
COMMIT;

SELECT * FROM test_parent_table;
SELECT * FROM ONLY test_parent_table;
DROP TABLE test_child_table CASCADE;
DROP TABLE test_parent_table CASCADE;

-- --- Test Case 10 ---
DROP TABLE IF EXISTS test_partitioned_table CASCADE;
DROP TABLE IF EXISTS test_partition_1 CASCADE;
DROP TABLE IF EXISTS test_partition_2 CASCADE;

CREATE TABLE test_partitioned_table (
    id INT,
    data TEXT,
    status VARCHAR(20)
) PARTITION BY LIST (status);

CREATE TABLE test_partition_1 PARTITION OF test_partitioned_table
    FOR VALUES IN ('ACTIVE');
CREATE TABLE test_partition_2 PARTITION OF test_partitioned_table
    FOR VALUES IN ('INACTIVE');

INSERT INTO test_partitioned_table VALUES
    (1, 'data1', 'ACTIVE'),
    (2, 'data2', 'INACTIVE'),
    (3, 'data3', 'ACTIVE');

BEGIN;
SELECT * FROM test_partitioned_table WHERE status = 'ACTIVE' FOR UPDATE;
UPDATE test_partitioned_table SET data = 'updated' WHERE status = 'ACTIVE';
COMMIT;

SELECT * FROM test_partitioned_table;
DROP TABLE test_partitioned_table CASCADE;

-- --- Test Case 11 ---
DROP TABLE IF EXISTS test_combo_locks CASCADE;
CREATE TABLE test_combo_locks (
    id SERIAL PRIMARY KEY,
    field1 INT,
    field2 INT,
    field3 INT,
    field4 INT,
    field5 INT
);

INSERT INTO test_combo_locks (field1, field2, field3, field4, field5)
SELECT i, i*2, i*3, i*4, i*5 FROM generate_series(1, 50) i;

BEGIN;
SELECT * FROM test_combo_locks WHERE id BETWEEN 5 AND 15 FOR UPDATE;
UPDATE test_combo_locks SET field1 = field1 + 1 WHERE id BETWEEN 5 AND 15;
COMMIT;

BEGIN;
SELECT * FROM test_combo_locks WHERE id BETWEEN 10 AND 20 FOR UPDATE;
UPDATE test_combo_locks SET field2 = field2 + 1 WHERE id BETWEEN 10 AND 20;
COMMIT;

BEGIN;
SELECT * FROM test_combo_locks WHERE id BETWEEN 12 AND 18 FOR UPDATE;
UPDATE test_combo_locks SET field3 = field3 + 1 WHERE id BETWEEN 12 AND 18;
COMMIT;

SELECT * FROM test_combo_locks WHERE id BETWEEN 5 AND 20 ORDER BY id;
DROP TABLE test_combo_locks CASCADE;

-- --- Test Case 12 ---
DROP TABLE IF EXISTS test_extreme_concurrency CASCADE;
CREATE TABLE test_extreme_concurrency (
    seq_id INT,
    data1 TEXT,
    data2 TEXT,
    data3 TEXT,
    data4 TEXT,
    data5 TEXT,
    data6 TEXT,
    PRIMARY KEY (seq_id)
);

INSERT INTO test_extreme_concurrency
SELECT i,
    'd1_' || i,
    'd2_' || i,
    'd3_' || i,
    'd4_' || i,
    'd5_' || i,
    'd6_' || i
FROM generate_series(1, 100) i;

BEGIN;
SELECT * FROM test_extreme_concurrency WHERE seq_id BETWEEN 10 AND 30 FOR UPDATE;
UPDATE test_extreme_concurrency
SET data1 = 'updated1_' || seq_id, data2 = 'updated2_' || seq_id
WHERE seq_id BETWEEN 10 AND 30;
COMMIT;

BEGIN;
SELECT * FROM test_extreme_concurrency WHERE seq_id BETWEEN 20 AND 40 FOR UPDATE;
UPDATE test_extreme_concurrency
SET data3 = 'updated3_' || seq_id, data4 = 'updated4_' || seq_id
WHERE seq_id BETWEEN 20 AND 40;
COMMIT;

BEGIN;
SELECT * FROM test_extreme_concurrency WHERE seq_id BETWEEN 30 AND 50 FOR UPDATE;
UPDATE test_extreme_concurrency
SET data5 = 'updated5_' || seq_id, data6 = 'updated6_' || seq_id
WHERE seq_id BETWEEN 30 AND 50;
COMMIT;

SELECT COUNT(*) FROM test_extreme_concurrency WHERE data1 LIKE 'updated%';
DROP TABLE test_extreme_concurrency CASCADE;

