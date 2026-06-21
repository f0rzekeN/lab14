-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS t1, t2, t3 CASCADE;
CREATE TABLE t1 (a int, val int);
CREATE TABLE t2 (a int, val int);
CREATE TABLE t3 (a int, val int);
INSERT INTO t1 VALUES (1, 10), (2, 20);
INSERT INTO t2 VALUES (1, 100);
INSERT INTO t3 VALUES (2, 200);

SELECT * FROM (SELECT a, val FROM t2 UNION ALL SELECT a, val FROM t3) u;

SELECT t1.a, u.expr
FROM t1
LEFT JOIN (
    SELECT a, val + 1 AS expr FROM t2
    UNION ALL
    SELECT a, val + 2 AS expr FROM t3
) u ON t1.a = u.a;

SELECT *
FROM t1
LEFT JOIN LATERAL (
    SELECT val FROM t2 WHERE t2.a = t1.a
    UNION ALL
    SELECT val FROM t3 WHERE t3.a = t1.a
) u ON true;

DROP TABLE IF EXISTS t1, t2, t3 CASCADE;

