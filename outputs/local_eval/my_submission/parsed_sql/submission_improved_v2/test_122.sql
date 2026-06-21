-- ===== Commit 122 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_agg1 (val text);
INSERT INTO test_agg1 VALUES ('hello'), ('world');

-- === Main Test ===: aggregate with no finalfn (e.g., array_agg) returns transition value directly
SELECT array_agg(val ORDER BY val) FROM test_agg1;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_agg2 (val int);
INSERT INTO test_agg2 VALUES (1), (2), (3);

-- === Main Test ===: aggregate with expanded transition (avg uses int8_avg_accum)
SELECT avg(val) FROM test_agg2;

-- === Cleanup ===

