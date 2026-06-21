-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS t_simple CASCADE;
CREATE TABLE t_simple (id int);
INSERT INTO t_simple VALUES (1), (2);
DELETE FROM t_simple WHERE id = 1;
VACUUM t_simple;
DELETE FROM t_simple WHERE id = 2;

-- --- Test Case 2 ---
DROP TABLE IF EXISTS t_lock CASCADE;
CREATE TABLE t_lock (id int);
INSERT INTO t_lock VALUES (1);

-- Spawn background process to lock the row for 0.5 seconds
\! psql -X -c "BEGIN; SELECT * FROM t_lock WHERE id=1 FOR UPDATE; SELECT pg_sleep(0.5); COMMIT;" > /dev/null 2>&1 &

-- Give the background process a moment to establish the lock
SELECT pg_sleep(0.1);

-- This will block, wait for the background transaction to finish, and then evaluate the new if-condition
DELETE FROM t_lock WHERE id = 1;

-- --- Test Case 3 ---
DROP TABLE IF EXISTS t_multi CASCADE;
CREATE TABLE t_multi (id int);
INSERT INTO t_multi VALUES (1);

-- Spawn TWO background processes to lock the row FOR SHARE, creating a MultiXact lock
\! psql -X -c "BEGIN; SELECT * FROM t_multi WHERE id=1 FOR SHARE; SELECT pg_sleep(0.5); COMMIT;" > /dev/null 2>&1 &
\! psql -X -c "BEGIN; SELECT * FROM t_multi WHERE id=1 FOR SHARE; SELECT pg_sleep(0.5); COMMIT;" > /dev/null 2>&1 &

-- Give them time to establish the MultiXact
SELECT pg_sleep(0.1);

-- This will block, wait for the MultiXact to clear, and then evaluate the second new if-condition
DELETE FROM t_multi WHERE id = 1;

