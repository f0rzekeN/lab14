-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
CREATE TABLE tb_mx_concurrent (pk INT PRIMARY KEY, payload TEXT);
INSERT INTO tb_mx_concurrent VALUES (99, 'initial');

-- Execution: sequential updates mimicking concurrency in a single backend
BEGIN;
UPDATE tb_mx_concurrent SET payload = 'first update' WHERE pk = 99;
UPDATE tb_mx_concurrent SET payload = 'second update' WHERE pk = 99;
COMMIT;

-- Teardown
DROP TABLE tb_mx_concurrent CASCADE;

-- --- Test Case 2 ---
-- Setup
CREATE TABLE tb_mx_stale (pk integer primary key, info text) WITH (fillfactor = 75);
INSERT INTO tb_mx_stale VALUES (101, 'base payload');
CREATE TEMP TABLE tmp_saved_ctid(saved_tid tid) ON COMMIT PRESERVE ROWS;
INSERT INTO tmp_saved_ctid SELECT ctid FROM tb_mx_stale WHERE pk = 101;

-- Execution
UPDATE tb_mx_stale SET pk = 102, info = 'commit one' WHERE pk = 101;
UPDATE tb_mx_stale SET pk = 103, info = 'stale ctid attempt' WHERE ctid = (SELECT saved_tid FROM tmp_saved_ctid LIMIT 1);
SELECT * FROM tb_mx_stale WHERE ctid = (SELECT saved_tid FROM tmp_saved_ctid LIMIT 1) FOR UPDATE;

-- Teardown
DROP TABLE tb_mx_stale CASCADE;

-- --- Test Case 3 ---
-- Dynamically build the C extension in the current workspace to avoid hardcoded absolute paths.
-- We use base64 encoding to avoid any quote-escaping issues in JSON/Bash/SQL.
-- Then we dynamically generate a load.sql file with the resolved $(pwd) absolute path.
\! bash -c 'EXT_DIR="$(pwd)/mx111_ext"; rm -rf "$EXT_DIR"; mkdir -p "$EXT_DIR"; echo "I2luY2x1ZGUgInBvc3RncmVzLmgiCiNpbmNsdWRlICJmbWdyLmgiCiNpbmNsdWRlICJhY2Nlc3MvbXVsdGl4YWN0LmgiCiNpbmNsdWRlICJhY2Nlc3MvdHJhbnNhbS5oIgpQR19NT0RVTEVfTUFHSUM7ClBHX0ZVTkNUSU9OX0lORk9fVjEoZmlubGFiX214MTExX2ZvcmNlKTsKRGF0dW0gZmlubGFiX214MTExX2ZvcmNlKFBHX0ZVTkNUSU9OX0FSR1MpIHsKICAgIFRyYW5zYWN0aW9uSWQgeGlkID0gR2V0Q3VycmVudFRyYW5zYWN0aW9uSWQoKTsKICAgIE11bHRpWGFjdE1lbWJlciBtZW1iZXJzWzJdOwogICAgbWVtYmVyc1swXS54aWQgPSB4aWQ7CiAgICBtZW1iZXJzWzBdLnN0YXR1cyA9IE11bHRpWGFjdFN0YXR1c1VwZGF0ZTsKICAgIG1lbWJlcnNbMV0ueGlkID0geGlkICsgMTsKICAgIG1lbWJlcnNbMV0uc3RhdHVzID0gTXVsdGlYYWN0U3RhdHVzTm9LZXlVcGRhdGU7CiAgICAodm9pZCkgTXVsdGlYYWN0SWRDcmVhdGVGcm9tTWVtYmVycygyLCBtZW1iZXJzKTsKICAgIFBHX1JFVFVSTl9WT0lEKCk7Cn0=" | base64 -d > "$EXT_DIR/ext.c"; gcc -fPIC -shared $(pg_config --cflags) -I"$(pg_config --includedir-server)" -o "$EXT_DIR/ext.so" "$EXT_DIR/ext.c"; echo "CREATE OR REPLACE FUNCTION finlab_mx111_force() RETURNS void AS '\''"$EXT_DIR"/ext.so'\'', '\''finlab_mx111_force'\'' LANGUAGE C STRICT;" > "$EXT_DIR/load.sql"'

-- Execute the dynamically generated SQL script to load the extension
\i mx111_ext/load.sql

-- Call the function to trigger the target MultiXact error!
SELECT finlab_mx111_force();

