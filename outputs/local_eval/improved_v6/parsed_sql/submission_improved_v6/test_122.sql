-- ===== Commit 122 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_agg_ref CASCADE;
CREATE TABLE test_agg_ref (
    id int,
    val text,
    num numeric,
    data bytea,
    ts timestamp,
    jb jsonb
);

INSERT INTO test_agg_ref
SELECT
    i % 10,
    'text_val_' || i,
    (i * 1.5)::numeric,
    decode(repeat(to_hex(i), 4), 'hex'),
    '2024-01-01'::timestamp + (i || ' days')::interval,
    jsonb_build_object('key', 'value_' || i)
FROM generate_series(1, 2000) i;

SELECT max(val), sum(num), max(data::text), max(ts), max(jb) FROM test_agg_ref;

SELECT id, max(val), sum(num), max(data::text), max(jb) FROM test_agg_ref GROUP BY id;

SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;

EXPLAIN SELECT max(val), sum(num), max(data::text), max(jb) FROM test_agg_ref;
SELECT max(val), sum(num), max(data::text), max(jb) FROM test_agg_ref;

SELECT id, max(val) OVER (PARTITION BY id), sum(num) OVER (PARTITION BY id) FROM test_agg_ref LIMIT 10;

SELECT
    count(*),
    max(val),
    min(val),
    sum(num),
    avg(num),
    max(data::text),
    min(data::text),
    max(ts),
    min(ts),
    max(jb)
FROM test_agg_ref;

RESET max_parallel_workers_per_gather;
RESET parallel_setup_cost;
RESET parallel_tuple_cost;
RESET min_parallel_table_scan_size;

DROP TABLE IF EXISTS test_agg_ref CASCADE;

