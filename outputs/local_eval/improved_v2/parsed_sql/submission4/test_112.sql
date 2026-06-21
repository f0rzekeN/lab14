-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE TABLE p112(a int); INSERT INTO p112 SELECT generate_series(1,100); VACUUM p112; ANALYZE p112; VACUUM (FULL) p112; VACUUM ANALYZE p112; DROP TABLE p112;

