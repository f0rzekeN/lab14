-- ===== Commit 129 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Set up tables with plain storage to bypass TOAST compressions and keep tuples wide
DROP TABLE IF EXISTS t_hash1 CASCADE;
DROP TABLE IF EXISTS t_hash2 CASCADE;

CREATE TABLE t_hash1 (id INT, filler TEXT);
CREATE TABLE t_hash2 (id INT, filler TEXT);

ALTER TABLE t_hash1 ALTER COLUMN filler SET STORAGE PLAIN;
ALTER TABLE t_hash2 ALTER COLUMN filler SET STORAGE PLAIN;

INSERT INTO t_hash1 VALUES (1, repeat('a', 5000));
INSERT INTO t_hash2 VALUES (1, repeat('b', 5000));

-- Enforce the absolute minimal work_mem (64kB) and enable Hash Join specifically
SET work_mem = '64kB';
SET enable_nestloop = off;
SET enable_mergejoin = off;

-- Execution: Join tables. The large tuple width forces ExecChooseHashTableSize to hit the clamp branch
SELECT * FROM t_hash1 h1 JOIN t_hash2 h2 ON h1.id = h2.id;

-- Teardown
RESET work_mem;
RESET enable_nestloop;
RESET enable_mergejoin;
DROP TABLE IF EXISTS t_hash1 CASCADE;
DROP TABLE IF EXISTS t_hash2 CASCADE;

