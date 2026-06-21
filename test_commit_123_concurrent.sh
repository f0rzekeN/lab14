#!/bin/bash
# ============================================================================
-- Commit 123: Multi-Session Concurrent Test (Pure SQL)
-- Strategy: Launch multiple psql sessions to create contention on page space
-- This still executes only SQL, no C extensions or direct API calls
# ============================================================================

DBNAME="${DBNAME:-postgres}"
HOST="${HOST:-/tmp}"
PORT="${PORT:-5432}"
PSQL="psql -X -h $HOST -p $PORT -d $DBNAME"

echo "=== Commit 123 Concurrent SQL Test ==="
echo "Starting concurrent sessions to trigger RelationGetBufferForTuple retry..."

# Create test table
$PSQL -c "
DROP TABLE IF EXISTS h123_concurrent_full;
CREATE TABLE h123_concurrent_full (
    id INT PRIMARY KEY,
    data TEXT
) WITH (fillfactor=10);

INSERT INTO h123_concurrent_full
SELECT g, repeat('x', 50)
FROM generate_series(1, 400) AS g;

VACUUM (FREEZE) h123_concurrent_full;
ANALYZE h123_concurrent_full;
"

# Function to run UPDATE session
run_update_session() {
    local session_id=$1
    local start_id=$2
    local end_id=$3
    local size=$4

    $PSQL << EOF
SET statement_timeout = '30s';
UPDATE h123_concurrent_full
SET data = repeat('s${session_id}', ${size})
WHERE id BETWEEN ${start_id} AND ${end_id};
EOF
}

# Launch 8 concurrent UPDATE sessions
echo "Launching 8 concurrent UPDATE sessions..."

# Session 1-4: Medium sized updates
run_update_session 1 1 50 200 &
run_update_session 2 51 100 200 &
run_update_session 3 101 150 200 &
run_update_session 4 151 200 200 &

# Session 5-6: Large updates
run_update_session 5 201 250 400 &
run_update_session 6 251 300 400 &

# Session 7-8: Very large updates (likely to trigger page extension)
run_update_session 7 301 350 600 &
run_update_session 8 351 400 600 &

# Wait for all background sessions
wait

echo "All sessions completed. Verifying data..."

$PSQL -c "
SELECT COUNT(*) as total_rows,
       COUNT(DISTINCT id) as unique_ids,
       pg_size_pretty(pg_total_relation_size('h123_concurrent_full')) as table_size
FROM h123_concurrent_full;
"

# Cleanup
$PSQL -c "DROP TABLE IF EXISTS h123_concurrent_full;"

echo "Test completed."
