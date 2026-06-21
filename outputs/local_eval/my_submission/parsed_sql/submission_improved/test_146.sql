-- ===== Commit 146 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT PRIMARY KEY, val TEXT);
CREATE TABLE merge_t2 (id INT PRIMARY KEY, val TEXT);
-- Interleaved unmatched rows to force both advancing outer (<0) and advancing inner (>0)
INSERT INTO merge_t1 VALUES (1, 'outer'), (3, 'outer'), (5, 'outer'), (7, 'outer'), (9, 'outer');
INSERT INTO merge_t2 VALUES (2, 'inner'), (3, 'inner'), (4, 'inner'), (8, 'inner'), (10, 'inner');

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
RESET enable_hashjoin;
RESET enable_nestloop;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);
INSERT INTO merge_t1 VALUES (2, 'outer'), (1, 'outer');  -- out of order
INSERT INTO merge_t2 VALUES (1, 'inner'), (2, 'inner');

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
BEGIN;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
RESET enable_hashjoin;
RESET enable_nestloop;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);
INSERT INTO merge_t1 VALUES (1, 'outer'), (2, 'outer');
INSERT INTO merge_t2 VALUES (2, 'inner'), (1, 'inner');  -- out of order

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
BEGIN;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;
ROLLBACK;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
RESET enable_hashjoin;
RESET enable_nestloop;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);
INSERT INTO merge_t1 VALUES (1, 'outer'), (NULL, 'outer_null'), (2, 'outer');
INSERT INTO merge_t2 VALUES (1, 'inner'), (NULL, 'inner_null'), (2, 'inner');

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
RESET enable_hashjoin;
RESET enable_nestloop;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
CREATE TABLE merge_t1 (id INT, val TEXT);
CREATE TABLE merge_t2 (id INT, val TEXT);

-- Execution
SET enable_hashjoin = off;
SET enable_nestloop = off;
SET enable_mergejoin = on;
SELECT * FROM merge_t1 JOIN merge_t2 ON merge_t1.id = merge_t2.id;

-- Teardown
DROP TABLE IF EXISTS merge_t1 CASCADE;
DROP TABLE IF EXISTS merge_t2 CASCADE;
RESET enable_hashjoin;
RESET enable_nestloop;

