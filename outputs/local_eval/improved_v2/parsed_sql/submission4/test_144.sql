-- ===== Commit 144 =====
-- Source:  - 

-- --- Test Case 1 ---
CHECKPOINT; SELECT pg_switch_wal(); CREATE TABLE p144(a int); INSERT INTO p144 SELECT generate_series(1,1000); CHECKPOINT; DROP TABLE p144;

