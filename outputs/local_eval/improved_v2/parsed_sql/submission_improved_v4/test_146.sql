-- ===== Commit 146 =====
-- Source:  - 

-- --- Test Case 1 ---
SELECT 1;

-- --- Test Case 2 ---
DROP SCHEMA IF EXISTS ma_146_v8 CASCADE;
CREATE SCHEMA ma_146_v8;
SET search_path = ma_146_v8, public;
CREATE TYPE ma_146_key AS (v int);
CREATE SEQUENCE ma_146_seq START 1;
SET ma_146.flip_after = 100000000;
CREATE FUNCTION ma_146_cmp(a ma_146_key, b ma_146_key) RETURNS int
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  av int;
  bv int;
  base int;
  n bigint;
  flip_after bigint;
BEGIN
  av := (a).v;
  bv := (b).v;
  IF av < bv THEN
    base := -1;
  ELSIF av > bv THEN
    base := 1;
  ELSE
    base := 0;
  END IF;

  n := nextval('ma_146_seq');
  flip_after := COALESCE(NULLIF(current_setting('ma_146.flip_after', true), '')::bigint, 100000000);
  IF n > flip_after THEN
    base := -base;
  END IF;

  RETURN base;
END
$$;
CREATE FUNCTION ma_146_lt(a ma_146_key, b ma_146_key) RETURNS boolean LANGUAGE SQL IMMUTABLE AS $$ SELECT ma_146_cmp(a, b) < 0 $$;
CREATE FUNCTION ma_146_le(a ma_146_key, b ma_146_key) RETURNS boolean LANGUAGE SQL IMMUTABLE AS $$ SELECT ma_146_cmp(a, b) <= 0 $$;
CREATE FUNCTION ma_146_eq(a ma_146_key, b ma_146_key) RETURNS boolean
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
  RETURN ma_146_cmp(a, b) = 0;
END
$$;
CREATE FUNCTION ma_146_ge(a ma_146_key, b ma_146_key) RETURNS boolean LANGUAGE SQL IMMUTABLE AS $$ SELECT ma_146_cmp(a, b) >= 0 $$;
CREATE FUNCTION ma_146_gt(a ma_146_key, b ma_146_key) RETURNS boolean LANGUAGE SQL IMMUTABLE AS $$ SELECT ma_146_cmp(a, b) > 0 $$;
CREATE OPERATOR <# (LEFTARG = ma_146_key, RIGHTARG = ma_146_key, PROCEDURE = ma_146_lt);
CREATE OPERATOR <=# (LEFTARG = ma_146_key, RIGHTARG = ma_146_key, PROCEDURE = ma_146_le);
CREATE OPERATOR =# (LEFTARG = ma_146_key, RIGHTARG = ma_146_key, PROCEDURE = ma_146_eq, COMMUTATOR = =#, RESTRICT = eqsel, JOIN = eqjoinsel, MERGES);
CREATE OPERATOR >=# (LEFTARG = ma_146_key, RIGHTARG = ma_146_key, PROCEDURE = ma_146_ge);
CREATE OPERATOR ># (LEFTARG = ma_146_key, RIGHTARG = ma_146_key, PROCEDURE = ma_146_gt);
CREATE OPERATOR CLASS ma_146_key_ops DEFAULT FOR TYPE ma_146_key USING btree AS
  OPERATOR 1 <#,
  OPERATOR 2 <=#,
  OPERATOR 3 =#,
  OPERATOR 4 >=#,
  OPERATOR 5 >#,
  FUNCTION 1 ma_146_cmp(ma_146_key, ma_146_key);
CREATE TABLE ma_146_a(k ma_146_key);
CREATE TABLE ma_146_b(k ma_146_key);
INSERT INTO ma_146_a SELECT ROW(g)::ma_146_key FROM generate_series(1, 260) AS g;
INSERT INTO ma_146_b SELECT ROW(g)::ma_146_key FROM generate_series(1, 260) AS g;
ANALYZE ma_146_a;
ANALYZE ma_146_b;
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
ALTER SEQUENCE ma_146_seq RESTART WITH 1;
SET ma_146.flip_after = 1000;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT count(*)
FROM ma_146_a a
JOIN ma_146_b b ON a.k OPERATOR(ma_146_v8.=#) b.k;
SELECT last_value AS ma_146_after_1000 FROM ma_146_seq;
ALTER SEQUENCE ma_146_seq RESTART WITH 1;
SET ma_146.flip_after = 3000;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT count(*)
FROM ma_146_a a
JOIN ma_146_b b ON a.k OPERATOR(ma_146_v8.=#) b.k;
SELECT last_value AS ma_146_after_3000 FROM ma_146_seq;
ALTER SEQUENCE ma_146_seq RESTART WITH 1;
SET ma_146.flip_after = 6000;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT count(*)
FROM ma_146_a a
JOIN ma_146_b b ON a.k OPERATOR(ma_146_v8.=#) b.k;
SELECT last_value AS ma_146_after_6000 FROM ma_146_seq;
ALTER SEQUENCE ma_146_seq RESTART WITH 1;
SET ma_146.flip_after = 12000;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT count(*)
FROM ma_146_a a
JOIN ma_146_b b ON a.k OPERATOR(ma_146_v8.=#) b.k;
SELECT last_value AS ma_146_after_12000 FROM ma_146_seq;
RESET enable_mergejoin;
RESET enable_nestloop;
RESET enable_hashjoin;
RESET ma_146.flip_after;
RESET search_path;
DROP SCHEMA IF EXISTS ma_146_v8 CASCADE;

