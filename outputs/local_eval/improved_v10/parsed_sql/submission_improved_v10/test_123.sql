-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS h123_concurrent_full CASCADE;
CREATE TABLE h123_concurrent_full (
    id INT PRIMARY KEY,
    data TEXT
) WITH (fillfactor=100);

INSERT INTO h123_concurrent_full
SELECT g, repeat('x', 80)
FROM generate_series(1, 500) AS g;

VACUUM (FREEZE, ANALYZE) h123_concurrent_full;

UPDATE h123_concurrent_full
SET data = repeat('grow1', 200)
WHERE id BETWEEN 1 AND 100;

UPDATE h123_concurrent_full
SET data = repeat('grow2', 300)
WHERE id BETWEEN 101 AND 200;

VACUUM h123_concurrent_full;
UPDATE h123_concurrent_full
SET data = repeat('grow3', 400)
WHERE id BETWEEN 201 AND 300;

VACUUM h123_concurrent_full;
UPDATE h123_concurrent_full
SET data = repeat('grow4', 500)
WHERE id BETWEEN 301 AND 400;

VACUUM h123_concurrent_full;
UPDATE h123_concurrent_full
SET data = repeat('huge', 800)
WHERE id BETWEEN 401 AND 500;

DROP TABLE h123_concurrent_full;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS h123_multi_col CASCADE;
CREATE TABLE h123_multi_col (
    id INT PRIMARY KEY,
    col1 TEXT,
    col2 TEXT,
    col3 TEXT,
    col4 TEXT
) WITH (fillfactor=100);

INSERT INTO h123_multi_col
SELECT g,
       repeat('a', 50),
       NULL,
       NULL,
       NULL
FROM generate_series(1, 300) AS g;

VACUUM (FREEZE) h123_multi_col;

UPDATE h123_multi_col SET col2 = repeat('b', 100) WHERE id <= 75;
VACUUM h123_multi_col;
UPDATE h123_multi_col SET col3 = repeat('c', 150) WHERE id BETWEEN 76 AND 150;
VACUUM h123_multi_col;
UPDATE h123_multi_col SET col4 = repeat('d', 200) WHERE id BETWEEN 151 AND 225;
VACUUM h123_multi_col;
UPDATE h123_multi_col SET col1 = repeat('e', 250) WHERE id BETWEEN 226 AND 300;

DROP TABLE h123_multi_col;

-- --- Test Case 3 ---
DROP TABLE IF EXISTS h123_hot CASCADE;
CREATE TABLE h123_hot (
    id INT,
    version INT,
    data TEXT,
    PRIMARY KEY (id, version)
) WITH (fillfactor=100);

INSERT INTO h123_hot
SELECT g % 100, g, repeat('v', 60)
FROM generate_series(1, 400) AS g;

VACUUM (FREEZE) h123_hot;

UPDATE h123_hot SET data = repeat('new1', 120) WHERE id < 30;
VACUUM h123_hot;
UPDATE h123_hot SET data = repeat('new2', 180) WHERE id BETWEEN 30 AND 60;
VACUUM h123_hot;
UPDATE h123_hot SET data = repeat('new3', 240) WHERE id BETWEEN 61 AND 90;

DROP TABLE h123_hot;

-- --- Test Case 4 ---
DROP TABLE IF EXISTS h123_pattern CASCADE;
CREATE TABLE h123_pattern (
    id INT PRIMARY KEY,
    payload TEXT,
    extra BYTEA
) WITH (fillfactor=100);

INSERT INTO h123_pattern
SELECT g,
       repeat('data', 20),
       decode(repeat(to_hex(g), 50), 'hex')
FROM generate_series(1, 250) AS g;

-- Round 1
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range1', 50) WHERE id BETWEEN 1 AND 40;

-- Round 2
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range2', 100) WHERE id BETWEEN 41 AND 80;

-- Round 3
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range3', 150) WHERE id BETWEEN 81 AND 120;
UPDATE h123_pattern SET extra = decode(repeat('FF', 100), 'hex') WHERE id BETWEEN 81 AND 120;

-- Round 4
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range4', 200) WHERE id BETWEEN 121 AND 160;

-- Round 5
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range5', 250) WHERE id BETWEEN 161 AND 200;
UPDATE h123_pattern SET extra = decode(repeat('AA', 150), 'hex') WHERE id BETWEEN 161 AND 200;

-- Round 6
VACUUM h123_pattern;
UPDATE h123_pattern SET payload = repeat('range6', 300) WHERE id BETWEEN 201 AND 240;

DROP TABLE h123_pattern;

-- --- Test Case 5 ---
DROP TABLE IF EXISTS h123_extreme CASCADE;
CREATE TABLE h123_extreme (
    id INT PRIMARY KEY,
    chunk TEXT DEFAULT repeat('initial', 30)
) WITH (fillfactor=10);

INSERT INTO h123_extreme SELECT generate_series(1, 200);

VACUUM h123_extreme;
UPDATE h123_extreme SET chunk = repeat('cycle1', 100);

VACUUM h123_extreme;
UPDATE h123_extreme SET chunk = repeat('cycle2', 150);

VACUUM h123_extreme;
UPDATE h123_extreme SET chunk = repeat('cycle3', 200);

DROP TABLE h123_extreme;

