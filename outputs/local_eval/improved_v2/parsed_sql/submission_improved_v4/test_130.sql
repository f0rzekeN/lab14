-- ===== Commit 130 =====
-- Source:  - 

-- --- Test Case 1 ---
SELECT 1;

-- --- Test Case 2 ---
SET client_min_messages = debug1;
SET debug_print_parse = on;
DROP TABLE IF EXISTS ma_130_constraint CASCADE;
CREATE TABLE ma_130_constraint (id int, val int);
ALTER TABLE ma_130_constraint
  ADD CONSTRAINT ma_130_check_not_valid CHECK (val > 0) NOT VALID;
ALTER TABLE ma_130_constraint
  ADD CONSTRAINT ma_130_check_valid CHECK (id >= 0);
SET debug_print_parse = off;
RESET client_min_messages;
DROP TABLE IF EXISTS ma_130_constraint CASCADE;

-- --- Test Case 3 ---
SET client_min_messages = debug1;
SET debug_print_parse = on;
SET debug_pretty_print = off;
DROP TABLE IF EXISTS ma_130_child CASCADE;
DROP TABLE IF EXISTS ma_130_parent CASCADE;
CREATE TABLE ma_130_parent (id int PRIMARY KEY);
CREATE TABLE ma_130_child (
  id int,
  parent_id int,
  CONSTRAINT ma_130_child_check CHECK (id > 0)
);
ALTER TABLE ma_130_child
  ADD CONSTRAINT ma_130_child_check_not_valid CHECK (parent_id > 0) NOT VALID;
ALTER TABLE ma_130_child
  ADD CONSTRAINT ma_130_child_fk FOREIGN KEY (parent_id) REFERENCES ma_130_parent(id) NOT VALID;
SET debug_print_parse = off;
RESET debug_pretty_print;
RESET client_min_messages;
DROP TABLE IF EXISTS ma_130_child CASCADE;
DROP TABLE IF EXISTS ma_130_parent CASCADE;

