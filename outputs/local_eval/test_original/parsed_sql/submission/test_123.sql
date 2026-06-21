-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- 1. Setup base table with 1000 rows. This ensures the bulk UPDATE will force hundreds of relation extensions.
DROP TABLE IF EXISTS v21_123_hio CASCADE;
CREATE TABLE v21_123_hio (id int, val text) WITH (autovacuum_enabled = off, fillfactor = 100);
INSERT INTO v21_123_hio SELECT g, repeat('A', 50) FROM generate_series(1, 1000) g;
VACUUM v21_123_hio;

-- 2. Dynamically generate the ultimate background concurrency script on a single line.
-- We use ''C'' to ensure the generated shell script contains valid 'C' strings for psql.
COPY (
  SELECT 'for v in {1..50}; do psql -h ' || split_part(current_setting('unix_socket_directories'), ',', 1) || ' -p ' || current_setting('port') || ' -d ' || current_database() || ' -c "VACUUM v21_123_hio;" >/dev/null 2>&1; done & for i in {1..35}; do (for j in {1..30}; do psql -h ' || split_part(current_setting('unix_socket_directories'), ',', 1) || ' -p ' || current_setting('port') || ' -d ' || current_database() || ' -c "INSERT INTO v21_123_hio VALUES (99, repeat(''C'', 1500));" >/dev/null 2>&1; done) & done'
) TO '/tmp/flood_123.sh';

-- 3. Launch the coordinated background flood explicitly using 'bash' (NOT 'sh')
\! bash /tmp/flood_123.sh &

-- Give bash a fraction of a second to spin up the concurrent loops
SELECT pg_sleep(0.3);

-- 4. Execute the bulk UPDATE.
-- This will extend the relation ~200 times. Each time, it transiently drops the lock.
-- The background VACUUM finds it, FSM updates it, and the background INSERTs steal it!
UPDATE v21_123_hio SET val = repeat('B', 1500);

-- 5. Wait for background storms to clear and Cleanup
SELECT pg_sleep(2.0);
DROP TABLE IF EXISTS v21_123_hio CASCADE;
\! rm -f /tmp/flood_123.sh

