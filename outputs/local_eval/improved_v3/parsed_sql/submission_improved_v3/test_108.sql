-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS ua_t1 CASCADE;
DROP TABLE IF EXISTS ua_t2 CASCADE;
DROP TABLE IF EXISTS ua_t3 CASCADE;
CREATE TABLE ua_t1 (id int, val int);
CREATE TABLE ua_t2 (id int, val int);
CREATE TABLE ua_t3 (id int, val int);
INSERT INTO ua_t1 SELECT g, g FROM generate_series(1,10) g;
INSERT INTO ua_t2 SELECT g, g*2 FROM generate_series(1,10) g;
INSERT INTO ua_t3 SELECT g, g*3 FROM generate_series(1,10) g;

-- Basic LEFT JOIN with UNION ALL subquery
SELECT t.id, sub.val
FROM ua_t1 t
LEFT JOIN (SELECT id, val FROM ua_t2 UNION ALL SELECT id, val FROM ua_t3) sub ON t.id = sub.id
ORDER BY t.id;

-- LEFT JOIN with UNION ALL containing expressions (generates PlaceHolderVars)
SELECT t.id, u.expr
FROM ua_t1 t
LEFT JOIN (
    SELECT id, val + 1 AS expr FROM ua_t2
    UNION ALL
    SELECT id, val + 2 AS expr FROM ua_t3
) u ON t.id = u.id
ORDER BY t.id;

-- Teardown
DROP TABLE IF EXISTS ua_t1 CASCADE;
DROP TABLE IF EXISTS ua_t2 CASCADE;
DROP TABLE IF EXISTS ua_t3 CASCADE;

