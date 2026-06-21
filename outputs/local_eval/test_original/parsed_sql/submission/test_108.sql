-- ===== Commit 108 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS t1, t2, t3 CASCADE;
CREATE TABLE t1 (a int, val int);
CREATE TABLE t2 (a int, val int);
CREATE TABLE t3 (a int, val int);
INSERT INTO t1 VALUES (1, 10), (2, 20);
INSERT INTO t2 VALUES (1, 100);
INSERT INTO t3 VALUES (2, 200);

-- Path 1: Basic UNION ALL to trigger early return in perform_pullup_replace_vars
-- Ensures the code correctly handles queries without PlaceHolderVars (lastPHId == 0)
SELECT * FROM (SELECT a, val FROM t2 UNION ALL SELECT a, val FROM t3) u;

-- Path 2: LEFT JOIN with a UNION ALL subquery containing expressions
-- Expressions on the nullable side of an outer join generate PlaceHolderVars (PHVs).
-- This forces root->glob->lastPHId != 0, hitting the new conditional substitute_phv_relids calls.
SELECT t1.a, u.expr
FROM t1
LEFT JOIN (
    SELECT a, val + 1 AS expr FROM t2
    UNION ALL
    SELECT a, val + 2 AS expr FROM t3
) u ON t1.a = u.a;

-- Path 3: Lateral JOIN with UNION ALL
-- Lateral references are another way to force PHVs and complex variable replacement during pullup.
SELECT *
FROM t1
LEFT JOIN LATERAL (
    SELECT val FROM t2 WHERE t2.a = t1.a
    UNION ALL
    SELECT val FROM t3 WHERE t3.a = t1.a
) u ON true;

-- Path 4: Simple subquery pull-up mixed with existing PHVs and AppendRelInfo
-- Pulls up a simple subquery after an outer join has established PHVs and a UNION ALL has established append_rel_list.
SELECT *
FROM (
    SELECT t1.a, sub1.expr
    FROM t1
    LEFT JOIN (SELECT a, val + 1 AS expr FROM t2) sub1 ON t1.a = sub1.a
) q1
CROSS JOIN (
    SELECT a FROM t2
    UNION ALL
    SELECT a FROM t3
) q2;

-- Teardown
DROP TABLE IF EXISTS t1, t2, t3 CASCADE;

