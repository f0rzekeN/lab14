-- ============================================================================
-- Commit 123: Pure SQL Test Case for heap_update retry path (hio.c)
-- Target: Lines 655-657 (GetVisibilityMapPins), 665-670 (goto loop), 673 (else if)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Test Case 1: Basic UPDATE with row growth to trigger page extension
-- Covers: GetVisibilityMapPins call path
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_basic CASCADE;
CREATE TABLE h123_basic (id INT PRIMARY KEY, data TEXT) WITH (fillfactor=10);

-- Insert enough data to fill several pages
INSERT INTO h123_basic SELECT generate_series(1, 200), repeat('x', 50);

-- Mark pages as all-visible (triggers VM operations)
VACUUM (FREEZE) h123_basic;

-- UPDATE rows to grow, triggering page extension and RelationGetBufferForTuple
UPDATE h123_basic SET data = repeat('y', 150) WHERE id BETWEEN 1 AND 20;

-- ----------------------------------------------------------------------------
-- Test Case 2: Fill pages to capacity, then UPDATE to force retry
-- Covers: goto loop path (len > PageGetHeapFreeSpace after GetVisibilityMapPins)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_full CASCADE;
CREATE TABLE h123_full (id INT PRIMARY KEY, data TEXT) WITH (fillfactor=10);

-- Fill pages near capacity
INSERT INTO h123_full SELECT generate_series(1, 500), repeat('a', 100);

-- Make some rows larger to consume more space
UPDATE h123_full SET data = repeat('b', 200) WHERE id <= 100;

-- VACUUM to set all-visible bits
VACUUM h123_full;

-- Now UPDATE to grow rows even more, likely triggering page splits
UPDATE h123_full SET data = repeat('c', 300) WHERE id BETWEEN 101 AND 150;

-- ----------------------------------------------------------------------------
-- Test Case 3: Multiple UPDATE operations with concurrent patterns
-- Uses DO blocks to simulate concurrent operations
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_concurrent CASCADE;
CREATE TABLE h123_concurrent (
    id INT PRIMARY KEY,
    payload1 TEXT,
    payload2 TEXT,
    payload3 TEXT
) WITH (fillfactor=5);

-- Fill with multiple columns to make updates expensive
INSERT INTO h123_concurrent
SELECT g, repeat('x', 50), NULL, NULL
FROM generate_series(1, 300) AS g;

-- VACUUM to mark pages all-visible
VACUUM (FREEZE, ANALYZE) h123_concurrent;

-- Sequential updates that grow rows
UPDATE h123_concurrent SET payload2 = repeat('y', 100) WHERE id <= 50;
UPDATE h123_concurrent SET payload3 = repeat('z', 150) WHERE id BETWEEN 51 AND 100;

-- ----------------------------------------------------------------------------
-- Test Case 4: Large UPDATE that requires multiple page extensions
-- Covers: repeated calls to RelationGetBufferForTuple with otherBuffer
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_large CASCADE;
CREATE TABLE h123_large (
    id INT PRIMARY KEY,
    chunk TEXT DEFAULT repeat('data', 10)
) WITH (fillfactor=15);

INSERT INTO h123_large SELECT generate_series(1, 400);
VACUUM h123_large;

-- Large UPDATE affecting many rows
UPDATE h123_large SET chunk = repeat('new_data', 50) WHERE id BETWEEN 1 AND 200;

-- ----------------------------------------------------------------------------
-- Test Case 5: HOT update scenario with page full condition
-- Covers: GetVisibilityMapPins when otherBuffer is set
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_hot CASCADE;
CREATE TABLE h123_hot (
    id INT,
    seq INT,
    data TEXT,
    PRIMARY KEY (id, seq)
) WITH (fillfactor=10);

INSERT INTO h123_hot
SELECT g % 100, g, repeat('x', 30)
FROM generate_series(1, 500) AS g;

VACUUM (FREEZE) h123_hot;

-- Updates that may trigger HOT updates with page relocation
UPDATE h123_hot SET data = repeat('y', 100) WHERE id < 50;

-- ----------------------------------------------------------------------------
-- Test Case 6: Edge case - UPDATE growing to near page size limit
-- Covers: edge case of PageGetHeapFreeSpace check
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_edge CASCADE;
CREATE TABLE h123_edge (id INT PRIMARY KEY, data TEXT) WITH (fillfactor=10);

-- Insert with varying sizes
INSERT INTO h123_edge
SELECT g, repeat('a'::text, (g % 5 + 1) * 100)
FROM generate_series(1, 200) AS g;

VACUUM h123_edge;

-- Grow rows to potentially exceed page capacity
UPDATE h123_edge SET data = repeat('b', 600) WHERE id BETWEEN 1 AND 30;

-- ----------------------------------------------------------------------------
-- Test Case 7: Multiple rounds of VACUUM + UPDATE
-- Covers: repeated VM operations and page extensions
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_rounds CASCADE;
CREATE TABLE h123_rounds (id INT PRIMARY KEY, val INT, payload TEXT) WITH (fillfactor=10);

INSERT INTO h123_rounds SELECT g, g, repeat('initial', 20) FROM generate_series(1, 150);

-- Round 1
VACUUM h123_rounds;
UPDATE h123_rounds SET payload = repeat('round1', 40) WHERE id <= 30;

-- Round 2
VACUUM h123_rounds;
UPDATE h123_rounds SET payload = repeat('round2', 60) WHERE id BETWEEN 31 AND 60;

-- Round 3
VACUUM h123_rounds;
UPDATE h123_rounds SET payload = repeat('round3', 80) WHERE id BETWEEN 61 AND 90;

-- ----------------------------------------------------------------------------
-- Cleanup
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS h123_basic CASCADE;
DROP TABLE IF EXISTS h123_full CASCADE;
DROP TABLE IF EXISTS h123_concurrent CASCADE;
DROP TABLE IF EXISTS h123_large CASCADE;
DROP TABLE IF EXISTS h123_hot CASCADE;
DROP TABLE IF EXISTS h123_edge CASCADE;
DROP TABLE IF EXISTS h123_rounds CASCADE;
