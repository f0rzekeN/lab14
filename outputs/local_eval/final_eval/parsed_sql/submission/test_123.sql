-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Prevent TOAST storage to force massive tuples directly on main heap pages
DROP TABLE IF EXISTS test_hio_panic CASCADE;
CREATE TABLE test_hio_panic (id INT PRIMARY KEY, val TEXT);
ALTER TABLE test_hio_panic ALTER COLUMN val SET STORAGE PLAIN;

-- Insert large values that fill roughly half of an 8KB page
INSERT INTO test_hio_panic VALUES (1, repeat('x', 4000));
INSERT INTO test_hio_panic VALUES (2, repeat('y', 4000));

-- Vacuum to mark these heap pages as all-visible to engage visibility map interaction during locks
VACUUM (FREEZE, ANALYZE) test_hio_panic;

-- Execution:
-- Perform a size-inflating UPDATE. Because the updated tuple is too big for the original page,
-- the system must lock the original buffer and attempt to find space or extend a new page,
-- invoking hio.c buffer locking, GetVisibilityMapPins, and free space evaluation loops.
UPDATE test_hio_panic SET val = repeat('z', 6000) WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_hio_panic CASCADE;

