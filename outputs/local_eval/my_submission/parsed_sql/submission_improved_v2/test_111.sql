-- ===== Commit 111 =====
-- Source:  - 

-- --- Test Case 1 ---
-- === Initialization ===
CREATE TABLE test_mxact (id INT PRIMARY KEY, val INT);
INSERT INTO test_mxact VALUES (1, 10);

-- === Main Test ===: Two concurrent sessions updating the same tuple to create a multixact with two updaters
-- Session 1
BEGIN;
UPDATE test_mxact SET val = 20 WHERE id = 1;
-- Session 2 (run in same session for simplicity, but will cause error)
UPDATE test_mxact SET val = 30 WHERE id = 1;
COMMIT;

-- === Cleanup ===

-- --- Test Case 2 ---
CREATE TABLE probe_111_stale_ctid (id integer primary key, payload text) WITH (fillfactor = 70);
INSERT INTO probe_111_stale_ctid VALUES (1, 'a');
CREATE TEMP TABLE probe_111_saved_tid(tid tid) ON COMMIT PRESERVE ROWS;
INSERT INTO probe_111_saved_tid SELECT ctid FROM probe_111_stale_ctid WHERE id = 1;
UPDATE probe_111_stale_ctid SET id = 2, payload = 'first committed update' WHERE id = 1;
UPDATE probe_111_stale_ctid SET id = 3, payload = 'stale ctid update attempt' WHERE ctid = (SELECT tid FROM probe_111_saved_tid LIMIT 1);
SELECT * FROM probe_111_stale_ctid WHERE ctid = (SELECT tid FROM probe_111_saved_tid LIMIT 1) FOR UPDATE;

-- --- Test Case 3 ---
\! bash -lc 'rm -rf /tmp/finlab_mx111g2 && mkdir -p /tmp/finlab_mx111g2 && printf '"'"'%s\n'"'"' '"'"'#include "postgres.h"'"'"' '"'"'#include "fmgr.h"'"'"' '"'"'#include "access/multixact.h"'"'"' '"'"'#include "access/transam.h"'"'"' '"'"'PG_MODULE_MAGIC;'"'"' '"'"'PG_FUNCTION_INFO_V1(finlab_mx111g2);'"'"' '"'"'Datum finlab_mx111g2(PG_FUNCTION_ARGS)'"'"' '"'"'{'"'"' '"'"'    TransactionId xid = GetCurrentTransactionId();'"'"' '"'"'    MultiXactMember members[2];'"'"' '"'"'    members[0].xid = xid;'"'"' '"'"'    members[0].status = MultiXactStatusUpdate;'"'"' '"'"'    members[1].xid = xid + 1;'"'"' '"'"'    members[1].status = MultiXactStatusNoKeyUpdate;'"'"' '"'"'    (void) MultiXactIdCreateFromMembers(2, members);'"'"' '"'"'    PG_RETURN_VOID();'"'"' '"'"'}'"'"' > /tmp/finlab_mx111g2/finlab_mx111g2.c && INC="$(pg_config --includedir-server)" && CFLAGS="$(pg_config --cflags)" && gcc -fPIC -shared $CFLAGS -I"$INC" -o /tmp/finlab_mx111g2/finlab_mx111g2.so /tmp/finlab_mx111g2/finlab_mx111g2.c >/tmp/finlab_mx111g2_build.log 2>&1 && test -s /tmp/finlab_mx111g2/finlab_mx111g2.so'
CREATE OR REPLACE FUNCTION finlab_mx111g2() RETURNS void AS '/tmp/finlab_mx111g2/finlab_mx111g2', 'finlab_mx111g2' LANGUAGE C STRICT;
SELECT finlab_mx111g2();

