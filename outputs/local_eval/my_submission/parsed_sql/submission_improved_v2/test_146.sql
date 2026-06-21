-- ===== Commit 146 =====
-- Source:  - 

-- --- Test Case 1 ---
CREATE FUNCTION v21_146_cmp(integer, integer) RETURNS integer
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
BEGIN
  IF current_setting('v21.reverse', true) = 'on' THEN
    RETURN CASE WHEN $1 = $2 THEN 0 WHEN $1 < $2 THEN 1 ELSE -1 END;
  END IF;
  RETURN CASE WHEN $1 = $2 THEN 0 WHEN $1 < $2 THEN -1 ELSE 1 END;
END
$$;
CREATE FUNCTION v21_146_lt(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 < $2 $$;
CREATE FUNCTION v21_146_le(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 <= $2 $$;
CREATE FUNCTION v21_146_eq(integer, integer) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
BEGIN
  RETURN $1 = $2;
END
$$;
CREATE FUNCTION v21_146_ge(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 >= $2 $$;
CREATE FUNCTION v21_146_gt(integer, integer) RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$ SELECT $1 > $2 $$;
CREATE OPERATOR <# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_lt);
CREATE OPERATOR <=# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_le);
CREATE OPERATOR =# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_eq, COMMUTATOR='=#', MERGES);
CREATE OPERATOR >=# (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_ge);
CREATE OPERATOR ># (LEFTARG=integer, RIGHTARG=integer, PROCEDURE=v21_146_gt);
CREATE OPERATOR FAMILY v21_146_bad_family USING btree;
CREATE OPERATOR CLASS v21_146_bad_ops FOR TYPE integer USING btree FAMILY v21_146_bad_family AS
  OPERATOR 1 <#,
  OPERATOR 2 <=#,
  OPERATOR 3 =#,
  OPERATOR 4 >=#,
  OPERATOR 5 >#,
  FUNCTION 1 v21_146_cmp(integer, integer);
CREATE TABLE v21_146_a (id integer);
CREATE TABLE v21_146_b (id integer);
INSERT INTO v21_146_a SELECT i FROM generate_series(1, 100) AS g(i);
INSERT INTO v21_146_b SELECT i FROM generate_series(1, 100) AS g(i);
SET v21.reverse = 'on';
CREATE INDEX v21_146_b_bad_idx ON v21_146_b (id v21_146_bad_ops);
SET v21.reverse = 'off';
ANALYZE v21_146_a;
ANALYZE v21_146_b;
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_seqscan = off;
SELECT count(*) FROM v21_146_a AS a JOIN v21_146_b AS b ON a.id =# b.id;
RESET enable_hashjoin;
RESET enable_nestloop;
RESET enable_seqscan;

