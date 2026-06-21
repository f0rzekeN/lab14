-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_hio_update CASCADE;
CREATE TABLE test_hio_update (id INT, val TEXT) WITH (fillfactor = 10);

INSERT INTO test_hio_update SELECT g, 'initial' FROM generate_series(1, 1000) g;

VACUUM test_hio_update;

UPDATE test_hio_update SET val = repeat('A', 500) WHERE id % 2 = 0;

DELETE FROM test_hio_update WHERE id % 3 = 0;

UPDATE test_hio_update SET val = repeat('B', 800) WHERE id % 5 = 0;

DROP TABLE IF EXISTS test_hio_update2 CASCADE;
CREATE TABLE test_hio_update2 (id INT, val TEXT, payload BYTEA) WITH (fillfactor = 10);

INSERT INTO test_hio_update2
SELECT g, 'test', decode(repeat(to_hex(g), 10), 'hex')
FROM generate_series(1, 500) g;

VACUUM test_hio_update2;

UPDATE test_hio_update2 SET payload = decode(repeat('FF', 200), 'hex') WHERE id % 2 = 0;

DROP TABLE IF EXISTS test_hio_update3 CASCADE;
CREATE TABLE test_hio_update3 (id INT PRIMARY KEY, data TEXT, large_payload TEXT) WITH (fillfactor = 10);

INSERT INTO test_hio_update3
SELECT g, 'data_' || g, repeat('payload', 50)
FROM generate_series(1, 300) g;

VACUUM test_hio_update3;

UPDATE test_hio_update3 SET large_payload = repeat('expanded', 200) WHERE id <= 50;

DROP TABLE IF EXISTS test_hio_update CASCADE;
DROP TABLE IF EXISTS test_hio_update2 CASCADE;
DROP TABLE IF EXISTS test_hio_update3 CASCADE;

