-- ===== Commit 113 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_endpoint_limit CASCADE;
CREATE TABLE test_endpoint_limit (
  id integer PRIMARY KEY,
  filler text
) WITH (fillfactor = 10);

INSERT INTO test_endpoint_limit SELECT i, 'survivor' FROM generate_series(1, 10) AS g(i);
ANALYZE test_endpoint_limit;

BEGIN;
INSERT INTO test_endpoint_limit
SELECT 100000 + i, repeat('a', 100) FROM generate_series(1, 5000) AS g(i);
ROLLBACK;

EXPLAIN SELECT * FROM test_endpoint_limit WHERE id > 100000;

DROP TABLE IF EXISTS test_endpoint_limit CASCADE;

