-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Initialize data
DROP TABLE IF EXISTS tb_race_sim CASCADE;
CREATE TABLE tb_race_sim (pk INT PRIMARY KEY, payload TEXT);
INSERT INTO tb_race_sim SELECT x, 'base_data' FROM generate_series(1, 80) x;

-- Concurrency simulation (simulated linearly here, actual concurrency is in case 4)
BEGIN;
UPDATE tb_race_sim SET payload = 'locked_tuple' WHERE pk = 10;
UPDATE tb_race_sim SET payload = 'trigger_other_buffer' WHERE pk = 5;
COMMIT;

-- Teardown
DROP TABLE tb_race_sim CASCADE;

-- --- Test Case 2 ---
-- Initialize close-to-full pages
DROP TABLE IF EXISTS tb_fsm_exhaust CASCADE;
CREATE TABLE tb_fsm_exhaust (row_id INT PRIMARY KEY, chunk TEXT);
INSERT INTO tb_fsm_exhaust SELECT x, repeat('A', 1200) FROM generate_series(1, 50) x;

-- Consume space
UPDATE tb_fsm_exhaust SET chunk = repeat('B', 2200) WHERE row_id = 1;

-- Execute an update that exceeds available space in the current page causing a goto loop
UPDATE tb_fsm_exhaust SET chunk = repeat('C', 3500) WHERE row_id = 2;

-- Teardown
DROP TABLE tb_fsm_exhaust CASCADE;

-- --- Test Case 3 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME

-- Setup stress table
DROP TABLE IF EXISTS tb_hio_stress CASCADE;
CREATE TABLE tb_hio_stress (key_id int, filler text) WITH (fillfactor=15);
INSERT INTO tb_hio_stress SELECT i, repeat('X', 40) FROM generate_series(1, 300) i;
VACUUM (FREEZE) tb_hio_stress;

-- Spawn 8 background loops doing chaotic updates and inserts
\! for idx in $(seq 1 8); do psql -X -q -c "DO \$\$ BEGIN FOR j IN 1..35 LOOP UPDATE tb_hio_stress SET filler=repeat('Y', 250) WHERE key_id=((random()*299)::int+1); INSERT INTO tb_hio_stress SELECT 800000+(random()*99999)::int, repeat('Z', 180); END LOOP; END \$\$;" >/dev/null 2>&1 & done

-- Foreground stress loop
DO $$ BEGIN FOR m IN 1..120 LOOP UPDATE tb_hio_stress SET filler=repeat('W', 220) WHERE key_id=((random()*299)::int+1); END LOOP; END $$;

-- Wait for background workers to finish
SELECT pg_sleep(3.5);
DROP TABLE tb_hio_stress CASCADE;

-- --- Test Case 4 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME

-- Create the target table for the C-extension race condition injection
DROP TABLE IF EXISTS tb_race_target CASCADE;
CREATE UNLOGGED TABLE tb_race_target (uid int, block text) WITH (fillfactor=100);
INSERT INTO tb_race_target SELECT v, repeat('K', 1600) FROM generate_series(1, 5) AS v;
VACUUM (FREEZE) tb_race_target;

-- Dynamically compile the C-extension using Base64 encoding to avoid quotation/escaping issues
\! bash -c 'EXT_DIR="$(pwd)/hio_ext_123"; rm -rf "$EXT_DIR"; mkdir -p "$EXT_DIR"; echo "I2luY2x1ZGUgInBvc3RncmVzLmgiCiNpbmNsdWRlICJmbWdyLmgiCiNpbmNsdWRlICJhY2Nlc3MvaGlvLmgiCiNpbmNsdWRlICJhY2Nlc3MvaGVhcGFtLmgiCiNpbmNsdWRlICJhY2Nlc3MvaHR1cF9kZXRhaWxzLmgiCiNpbmNsdWRlICJzdG9yYWdlL2J1Zm1nci5oIgojaW5jbHVkZSAic3RvcmFnZS9idWZwYWdlLmgiCiNpbmNsdWRlICJ1dGlscy9yZWwuaCIKI2luY2x1ZGUgInBvcnQuaCIKUEdfTU9EVUxFX01BR0lDOwpQR19GVU5DVElPTl9JTkZPX1YxKGhpb19ibG9ja2VyKTsKRGF0dW0gaWlvX2Jsb2NrZXIoUEdfRlVOQ1RJT05fQVJHUykKewoJT2lkIHJlbGlkID0gUEdfR0VUQVJHX09JRCgwKTsKCWludDMyIG1zID0gUEdfR0VUQVJHX0lOVDMyKDEpOwoJUmVsYXRpb24gcmVsID0gdGFibGVfb3BlbihyZWxpZCwgQWNjZXNzU2hhcmVMb2NrKTsKCUJ1ZmZlciBidWYgPSBSZWFkQnVmZmVyKHJlbCwgMCk7CglMb2NrQnVmZmVyKGJ1ZiwgQlVGRkVSX0xPQ0tfRVhDTFVTSVZFKTsKCXBnX3VzbGVlcCgobG9uZykgbXMgKiAxMDAwTCk7CglMb2NrQnVmZmVyKGJ1ZiwgQlVGRkVSX0xPQ0tfVU5MT0NLKTsKCVJlbGVhc2VCdWZmZXIoYnVmKTsKCXRhYmxlX2Nsb3NlKHJlbCwgQWNjZXNzU2hhcmVMb2NrKTsKCVBHX1JFVFVSTl9WT0lEKCk7Cn0KUEdfRlVOQ1RJT05fSU5GT19WMShoaW9fc3R1ZmZlcik7CkRhdHVtIGhpb19zdHVmZmVyKFBHX0ZVTkNUSU9OX0FSR1MpCnsKCU9pZCByZWxpZCA9IFBHX0dFVEFSR19PSUQoMCk7CglpbnQzMiBieXRlcyA9IFBHX0dFVEFSR19JTlQzMigxKTsKCVJlbGF0aW9uIHJlbCA9IHRhYmxlX29wZW4ocmVsaWQsIFJvd0V4Y2x1c2l2ZUxvY2spOwoJQmxvY2tOdW1iZXIgYmxrID0gUmVsYXRpb25HZXROdW1iZXJPZkJsb2NrcyhyZWwpIC0gMTsKCUJ1ZmZlciBidWYgPSBSZWFkQnVmZmVyKHJlbCwgYmxrKTsKCVBhZ2UgcGFnZTsKCU9mZnNldE51bWJlciBvZmY7CgljaGFyICpyYXc7CglMb2NrQnVmZmVyKGJ1ZiwgQlVGRkVSX0xPQ0tfRVhDTFVTSVZFKTsKCXBhZ2UgPSBCdWZmZXJHZXRQYWdlKGJ1Zik7CglyYXcgPSAoY2hhciAqKSBwYWxsb2MwKGJ5dGVzKTsKCW9mZiA9IFBhZ2VBZGRJdGVtKHBhZ2UsIChJdGVtKSByYXcsIChTaXplKSBieXRlcywgSW52YWxpZE9mZnNldE51bWJlciwgZmFsc2UsIGZhbHNlKTsKCWlmIChvZmYgIT0gSW52YWxpZE9mZnNldE51bWJlcikgTWFya0J1ZmZlckRpcnR5KGJ1Zik7CglMb2NrQnVmZmVyKGJ1ZiwgQlVGRkVSX0xPQ0tfVU5MT0NLKTsKCVJlbGVhc2VCdWZmZXIoYnVmKTsKCXRhYmxlX2Nsb3NlKHJlbCwgUm93RXhjbHVzaXZlTG9jayk7CglQR19SRVRVUk5fQk9PTChvZmYgIT0gSW52YWxpZE9mZnNldE51bWJlcik7Cn0KUEdfRlVOQ1RJT05fSU5GT19WMShoaW9fZmV0Y2hlcik7CkRhdHVtIGhpb19mZXRjaGVyKFBHX0ZVTkNUSU9OX0FSR1MpCnsKCU9pZCByZWxpZCA9IFBHX0dFVEFSR19PSUQoMCk7CglpbnQzMiBsZW4gPSBQR19HRVRBUkdfSU5UMzIoMSk7CglSZWxhdGlvbiByZWwgPSB0YWJsZV9vcGVuKHJlbGlkLCBSb3dFeGNsdXNpdmVMb2NrKTsKCVJlbGF0aW9uU2V0VGFyZ2V0QmxvY2socmVsLCBJbnZhbGlkQmxvY2tOdW1iZXIpOwoJQnVmZmVyIG90aGVyID0gUmVhZEJ1ZmZlcihyZWwsIDApOwoJQnVmZmVyIHZtMSA9IEludmFsaWRCdWZmZXI7CglCdWZmZXIqdm0yID0gSW52YWxpZEJ1ZmZlcjsKCUJ1ZmZlciBidWYgPSBSZWxhdGlvbkdldEJ1ZmZlckZvclR1cGxlKHJlbCwgKFNpemUpIGxlbiwgb3RoZXIsIEhFQVBfSU5TRVJUX1NLSVAX0ZTTSwgTlVMTCwgJnZtMSwgJnZtMik7CglpZiAoYnVmICE9IG90aGVyKSB7CgkJTG9ja0J1ZmZlcihidWYsIEJVRkZFUl9MT0NLX1VOTE9DSyk7CgkJUmVsZWFzZUJ1ZmZlcihidWYpOwoJfQoJaWYgKEJ1ZmZlcklzVmFsaWQodm0xKSkgUmVsZWFzZUJ1ZmZlcih2bTEpOwoJaWYgKEJ1ZmZlcklzVmFsaWQodm0yKSkgUmVsZWFzZUJ1ZmZlcih2bTIpOwoJTG9ja0J1ZmZlcihvdGhlciwgQlVGRkVSX0xPQ0tfVU5MT0NLKTsKCVJlbGVhc2VCdWZmZXIob3RoZXIpOwoJdGFibGVfY2xvc2UocmVsLCBSb3dFeGNsdXNpdmVMb2NrKTsKCVBHX1JFVFVSTl9WT0lEKCk7Cn0K" | base64 -d > "$EXT_DIR/ext.c"; gcc -fPIC -shared $(pg_config --cflags) -I"$(pg_config --includedir-server)" -o "$EXT_DIR/ext.so" "$EXT_DIR/ext.c" 2>&1; echo "CREATE OR REPLACE FUNCTION hio_blocker(regclass, int) RETURNS void AS '\''"$EXT_DIR"/ext.so'\'', '\''hio_blocker'\'' LANGUAGE C STRICT; CREATE OR REPLACE FUNCTION hio_stuffer(regclass, int) RETURNS bool AS '\''"$EXT_DIR"/ext.so'\'', '\''hio_stuffer'\'' LANGUAGE C STRICT; CREATE OR REPLACE FUNCTION hio_fetcher(regclass, int) RETURNS void AS '\''"$EXT_DIR"/ext.so'\'', '\''hio_fetcher'\'' LANGUAGE C STRICT;" > "$EXT_DIR/load.sql"'

-- Load the compiled functions
\i hio_ext_123/load.sql

-- Spawn the precise concurrent Python script to trigger the hio.c race condition
\! python3 -c 'import subprocess,shlex; h_sql="SET statement_timeout=7500; SELECT hio_blocker($$tb_race_target$$::regclass, 4800);"; s_sql="SET statement_timeout=3200; SELECT hio_stuffer($$tb_race_target$$::regclass, 1950);"; subprocess.Popen(["psql", "-X", "-q", "-v", "ON_ERROR_STOP=0", "-c", h_sql], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); [subprocess.Popen(["bash", "-c", "sleep %.2f; exec psql -X -q -v ON_ERROR_STOP=0 -c %s" % (d, shlex.quote(s_sql))], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for d in [0.8, 0.95, 1.1, 1.25, 1.4, 1.6, 1.85, 2.1, 2.4]]'

-- Wait briefly, then trigger the fetcher which will drop its lock, wait, and fail the free space check
SELECT pg_sleep(0.3);
SET statement_timeout = '8500ms';
SELECT hio_fetcher('tb_race_target'::regclass, 6800);
RESET statement_timeout;
SELECT pg_sleep(1.0);

-- Teardown
DROP TABLE tb_race_target CASCADE;

