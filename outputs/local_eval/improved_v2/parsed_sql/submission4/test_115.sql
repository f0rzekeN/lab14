-- ===== Commit 115 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE TABLE p115(a int); INSERT INTO p115 VALUES(1); UPDATE p115 SET a=2; VACUUM FREEZE p115; DELETE FROM p115; VACUUM p115; DROP TABLE p115;

