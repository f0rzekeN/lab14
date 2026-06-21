-- ===== Commit 140 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS t_140_lock CASCADE;
CREATE TABLE t_140_lock (id INT PRIMARY KEY);
INSERT INTO t_140_lock VALUES (1);

BEGIN;
-- IndexScan triggers successful heap_fetch_extended
SELECT * FROM t_140_lock WHERE id = 1 FOR UPDATE;

SAVEPOINT sp;
UPDATE t_140_lock SET id = 2 WHERE id = 1;
ROLLBACK TO sp;

-- Triggers locking on reverted tuple
SELECT * FROM t_140_lock WHERE id = 1 FOR UPDATE;
COMMIT;

DROP TABLE t_140_lock;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS t_140_chain CASCADE;
DROP TABLE IF EXISTS old_tid_140 CASCADE;
CREATE TABLE t_140_chain (id INT PRIMARY KEY, val INT, payload TEXT) WITH (fillfactor = 50);
INSERT INTO t_140_chain VALUES (1, 0, repeat('a', 100));

BEGIN;
CREATE TEMP TABLE old_tid_140 AS SELECT ctid AS tid FROM t_140_chain WHERE id = 1;
UPDATE t_140_chain SET val = 1, payload = repeat('b', 1000) WHERE id = 1;
UPDATE t_140_chain SET val = 2, payload = repeat('c', 1000) WHERE id = 1;

-- TidScan on invisible older version triggers keep_buf=false path
SELECT * FROM t_140_chain WHERE ctid = (SELECT tid FROM old_tid_140) FOR UPDATE;
COMMIT;

DROP TABLE t_140_chain, old_tid_140;

