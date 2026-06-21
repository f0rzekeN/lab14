-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE TABLE ua_t1 (id int, val int);
CREATE TABLE ua_t2 (id int, val int);
INSERT INTO ua_t1 SELECT g, g FROM generate_series(1,10) g;
INSERT INTO ua_t2 SELECT g, g*2 FROM generate_series(1,10) g;
SELECT t.id, sub.val
FROM ua_t1 t
LEFT JOIN (SELECT id, val FROM ua_t1 UNION ALL SELECT id, val FROM ua_t2) sub ON t.id = sub.id
ORDER BY t.id;

