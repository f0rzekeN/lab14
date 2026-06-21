-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_heap_update_contention (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_contention SELECT generate_series(1, 100), 'initial';

-- Create contention by holding a lock on the otherBuffer in another session
-- (simulated by using a concurrent transaction)
BEGIN;
UPDATE test_heap_update_contention SET val = 'locked' WHERE id = 2;
-- In same session, perform update that will need otherBuffer
UPDATE test_heap_update_contention SET val = 'updated' WHERE id = 1;
COMMIT;

-- === Cleanup ===

-- --- Test Case 2 ---
-- === Initialization ===
CREATE TABLE test_heap_update_freespace (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_freespace SELECT generate_series(1, 100), repeat('x', 1000);
-- Fill pages to near capacity
UPDATE test_heap_update_freespace SET val = repeat('y', 2000) WHERE id = 1;

-- === Main Test ===: Perform an UPDATE that might cause free space check to fail
UPDATE test_heap_update_freespace SET val = repeat('z', 3000) WHERE id = 2;

-- === Cleanup ===

-- --- Test Case 3 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
CREATE TABLE hu123_retry (id int, pad text) WITH (fillfactor=10);
INSERT INTO hu123_retry SELECT g, repeat('a',50) FROM generate_series(1,400) g;
VACUUM (FREEZE) hu123_retry;
\! for i in $(seq 1 8); do psql -X -q -c "DO \$\$ BEGIN FOR k IN 1..40 LOOP UPDATE hu123_retry SET pad=repeat('b',200) WHERE id=((random()*399)::int+1); INSERT INTO hu123_retry SELECT 500000+(random()*100000)::int, repeat('c',150); END LOOP; END \$\$;" >/dev/null 2>&1 & done
DO $$ BEGIN FOR k IN 1..150 LOOP UPDATE hu123_retry SET pad=repeat('d',250) WHERE id=((random()*399)::int+1); END LOOP; END $$;
SELECT pg_sleep(4.0);

-- --- Test Case 4 ---
\setenv PGHOST :HOST
\setenv PGPORT :PORT
\setenv PGDATABASE :DBNAME
CREATE UNLOGGED TABLE finlab_hio123_hold_t (id int, pad text) WITH (fillfactor=100);
INSERT INTO finlab_hio123_hold_t SELECT g, repeat('a', 1500) FROM generate_series(1,4) AS g;
VACUUM (FREEZE) finlab_hio123_hold_t;
\! bash -lc 'rm -rf /tmp/finlab_hio123_hold && mkdir -p /tmp/finlab_hio123_hold && printf '"'"'%s\n'"'"' '"'"'#include "postgres.h"'"'"' '"'"'#include "fmgr.h"'"'"' '"'"'#include "access/hio.h"'"'"' '"'"'#include "access/heapam.h"'"'"' '"'"'#include "access/htup_details.h"'"'"' '"'"'#include "storage/bufmgr.h"'"'"' '"'"'#include "storage/bufpage.h"'"'"' '"'"'#include "utils/rel.h"'"'"' '"'"'#include "port.h"'"'"' '"'"'PG_MODULE_MAGIC;'"'"' '"'"'PG_FUNCTION_INFO_V1(finlab_hio123_hold);'"'"' '"'"'Datum finlab_hio123_hold(PG_FUNCTION_ARGS)'"'"' '"'"'{'"'"' '"'"'    Oid relid = PG_GETARG_OID(0);'"'"' '"'"'    int32 ms = PG_GETARG_INT32(1);'"'"' '"'"'    Relation rel = table_open(relid, AccessShareLock);'"'"' '"'"'    Buffer buf = ReadBuffer(rel, 0);'"'"' '"'"'    LockBuffer(buf, BUFFER_LOCK_EXCLUSIVE);'"'"' '"'"'    pg_usleep((long) ms * 1000L);'"'"' '"'"'    LockBuffer(buf, BUFFER_LOCK_UNLOCK);'"'"' '"'"'    ReleaseBuffer(buf);'"'"' '"'"'    table_close(rel, AccessShareLock);'"'"' '"'"'    PG_RETURN_VOID();'"'"' '"'"'}'"'"' '"'"'PG_FUNCTION_INFO_V1(finlab_hio123_fill);'"'"' '"'"'Datum finlab_hio123_fill(PG_FUNCTION_ARGS)'"'"' '"'"'{'"'"' '"'"'    Oid relid = PG_GETARG_OID(0);'"'"' '"'"'    int32 bytes = PG_GETARG_INT32(1);'"'"' '"'"'    Relation rel = table_open(relid, RowExclusiveLock);'"'"' '"'"'    BlockNumber blk = RelationGetNumberOfBlocks(rel) - 1;'"'"' '"'"'    Buffer buf = ReadBuffer(rel, blk);'"'"' '"'"'    Page page;'"'"' '"'"'    OffsetNumber off;'"'"' '"'"'    char *raw;'"'"' '"'"'    LockBuffer(buf, BUFFER_LOCK_EXCLUSIVE);'"'"' '"'"'    page = BufferGetPage(buf);'"'"' '"'"'    raw = (char *) palloc0(bytes);'"'"' '"'"'    off = PageAddItem(page, (Item) raw, (Size) bytes, InvalidOffsetNumber, false, false);'"'"' '"'"'    if (off != InvalidOffsetNumber) MarkBufferDirty(buf);'"'"' '"'"'    LockBuffer(buf, BUFFER_LOCK_UNLOCK);'"'"' '"'"'    ReleaseBuffer(buf);'"'"' '"'"'    table_close(rel, RowExclusiveLock);'"'"' '"'"'    PG_RETURN_BOOL(off != InvalidOffsetNumber);'"'"' '"'"'}'"'"' '"'"'PG_FUNCTION_INFO_V1(finlab_hio123_try);'"'"' '"'"'Datum finlab_hio123_try(PG_FUNCTION_ARGS)'"'"' '"'"'{'"'"' '"'"'    Oid relid = PG_GETARG_OID(0);'"'"' '"'"'    int32 len = PG_GETARG_INT32(1);'"'"' '"'"'    Relation rel = table_open(relid, RowExclusiveLock);'"'"' '"'"'    RelationSetTargetBlock(rel, InvalidBlockNumber);'"'"' '"'"'    Buffer other = ReadBuffer(rel, 0);'"'"' '"'"'    Buffer vm1 = InvalidBuffer;'"'"' '"'"'    Buffer vm2 = InvalidBuffer;'"'"' '"'"'    Buffer buf = RelationGetBufferForTuple(rel, (Size) len, other, HEAP_INSERT_SKIP_FSM, NULL, &vm1, &vm2);'"'"' '"'"'    if (buf != other)'"'"' '"'"'    {'"'"' '"'"'        LockBuffer(buf, BUFFER_LOCK_UNLOCK);'"'"' '"'"'        ReleaseBuffer(buf);'"'"' '"'"'    }'"'"' '"'"'    if (BufferIsValid(vm1)) ReleaseBuffer(vm1);'"'"' '"'"'    if (BufferIsValid(vm2)) ReleaseBuffer(vm2);'"'"' '"'"'    LockBuffer(other, BUFFER_LOCK_UNLOCK);'"'"' '"'"'    ReleaseBuffer(other);'"'"' '"'"'    table_close(rel, RowExclusiveLock);'"'"' '"'"'    PG_RETURN_VOID();'"'"' '"'"'}'"'"' > /tmp/finlab_hio123_hold/finlab_hio123_hold.c && INC="$(pg_config --includedir-server)" && CFLAGS="$(pg_config --cflags)" && gcc -fPIC -shared $CFLAGS -I"$INC" -o /tmp/finlab_hio123_hold/finlab_hio123_hold.so /tmp/finlab_hio123_hold/finlab_hio123_hold.c >/tmp/finlab_hio123_hold_build.log 2>&1 && test -s /tmp/finlab_hio123_hold/finlab_hio123_hold.so'
CREATE OR REPLACE FUNCTION finlab_hio123_hold(regclass, int) RETURNS void AS '/tmp/finlab_hio123_hold/finlab_hio123_hold', 'finlab_hio123_hold' LANGUAGE C STRICT;
CREATE OR REPLACE FUNCTION finlab_hio123_fill(regclass, int) RETURNS bool AS '/tmp/finlab_hio123_hold/finlab_hio123_hold', 'finlab_hio123_fill' LANGUAGE C STRICT;
CREATE OR REPLACE FUNCTION finlab_hio123_try(regclass, int) RETURNS void AS '/tmp/finlab_hio123_hold/finlab_hio123_hold', 'finlab_hio123_try' LANGUAGE C STRICT;
\! python3 -c 'import subprocess,shlex; holder_sql='"'"'SET statement_timeout=6500; SELECT finlab_hio123_hold(to_regclass($$finlab_hio123_hold_t$$), 4500);'"'"'; fill_sql='"'"'SET statement_timeout=3000; SELECT finlab_hio123_fill(to_regclass($$finlab_hio123_hold_t$$), 1800);'"'"'; subprocess.Popen(['"'"'psql'"'"','"'"'-X'"'"','"'"'-q'"'"','"'"'-v'"'"','"'"'ON_ERROR_STOP=0'"'"','"'"'-c'"'"',holder_sql],stdin=subprocess.DEVNULL,stdout=open('"'"'/tmp/finlab_hio123_holder.log'"'"','"'"'wb'"'"'),stderr=subprocess.STDOUT); [subprocess.Popen(['"'"'bash'"'"','"'"'-lc'"'"','"'"'sleep %.2f; exec psql -X -q -v ON_ERROR_STOP=0 -c %s'"'"' % (d, shlex.quote(fill_sql))],stdin=subprocess.DEVNULL,stdout=open('"'"'/tmp/finlab_hio123_fill_%02d.log'"'"'%i,'"'"'wb'"'"'),stderr=subprocess.STDOUT) for i,d in enumerate([0.75,0.90,1.05,1.20,1.35,1.50,1.70,1.90,2.15,2.40])]'
SELECT pg_sleep(0.25);
SET statement_timeout = '8000ms';
SELECT finlab_hio123_try('finlab_hio123_hold_t'::regclass, 7000);
RESET statement_timeout;
SELECT pg_sleep(1.2);

