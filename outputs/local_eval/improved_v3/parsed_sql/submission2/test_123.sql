-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Use a very low fillfactor so pages fill quickly, forcing UPDATEs to move tuples to new pages (triggering otherBuffer logic)
DROP TABLE IF EXISTS test_hio_update CASCADE;
CREATE TABLE test_hio_update (id INT, val TEXT) WITH (fillfactor = 10);

-- Insert initial data (spreads across many pages due to low fillfactor)
INSERT INTO test_hio_update SELECT g, 'initial' FROM generate_series(1, 1000) g;

-- Vacuum to set the all-visible flags and initialize FSM.
-- This is strictly required to hit GetVisibilityMapPins during the subsequent update.
VACUUM test_hio_update;

-- Execution 1: Expand tuple size significantly.
-- The tuple cannot fit in the old page, forcing RelationGetBufferForTuple with otherBuffer.
-- This covers GetVisibilityMapPins and the 'else if' branch.
UPDATE test_hio_update SET val = repeat('A', 500) WHERE id % 2 = 0;

-- Execution 2: Create FSM (Free Space Map) fragmentation.
-- Deleting rows frees up space but FSM might not perfectly reflect it immediately.
DELETE FROM test_hio_update WHERE id % 3 = 0;

-- Execution 3: Perform another massive update.
-- This attempts to exploit FSM staleness. If the FSM suggests a page has space,
-- but upon locking we find it doesn't (len > PageGetHeapFreeSpace), it triggers the 'goto loop' logic.
UPDATE test_hio_update SET val = repeat('B', 800) WHERE id % 5 = 0;

-- Teardown
DROP TABLE IF EXISTS test_hio_update CASCADE;

