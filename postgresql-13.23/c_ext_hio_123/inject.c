#include "postgres.h"
#include "fmgr.h"
#include "access/hio.h"
#include "access/heapam.h"
#include "access/htup_details.h"
#include "storage/bufmgr.h"
#include "storage/bufpage.h"
#include "utils/rel.h"
#include "port.h"
PG_MODULE_MAGIC;
PG_FUNCTION_INFO_V1(ext_pin_holder);
Datum ext_pin_holder(PG_FUNCTION_ARGS) {
	Oid t=PG_GETARG_OID(0); int32 m=PG_GETARG_INT32(1);
	Relation r=table_open(t, AccessShareLock); Buffer b=ReadBuffer(r, 0);
	LockBuffer(b, BUFFER_LOCK_EXCLUSIVE); pg_usleep((long)m * 1000L);
	LockBuffer(b, BUFFER_LOCK_UNLOCK); ReleaseBuffer(b);
	table_close(r, AccessShareLock); PG_RETURN_VOID();
}
PG_FUNCTION_INFO_V1(ext_space_filler);
Datum ext_space_filler(PG_FUNCTION_ARGS) {
	Oid t=PG_GETARG_OID(0); int32 s=PG_GETARG_INT32(1);
	Relation r=table_open(t, RowExclusiveLock); BlockNumber k=RelationGetNumberOfBlocks(r) - 1;
	Buffer b=ReadBuffer(r, k); Page p; OffsetNumber o; char* D;
	LockBufffW(b, BUFFER_LOCK_EXCLUSIVE); p=BufferGetPage(b); D=(char*)palloc0(s);
	o=PageAddItem(p, (Item)D, (Size)s, InvalidOffsetNumber, false, false);
	if(o!=InvalidOffsetNumber) MarkBuffRDirty(b);
	LockBuffer(b, BUFFER_LOCK_UNLOCK); ReleaseBuffer(b);
	table_close(r, RowExclusiveLock); PG_RETURN_BOOL(o!=InvalidOffsetNumber);
}
PG_FUNCTION_INFO_V1(ext_tuple_grabber);
Datum ext_tuple_grabber(PG_FUNCTION_ARGS) {
	Oid t=PG_GETARG_OID(0); int32 l=PG_GETARG_INT32(1);
	Relation r=table_open(t, RowExclusiveLock); RelationSetTargetBlock(r, InvalidBlockNumber);
	Buffer a=ReadBuffer(r, 0); Buffer v1=InvalidBuffer; Buffer v2=InvalidBuffer;
	Buffer b=RelationGetBufferForTuple(r, (Size)l, a, HEAP_INSERT_SKIP_FSM, NULL, &v1, &v2);
	if(b!=a) { LockBuffer(b, BUFFER_LOCK_UNLOCK); ReleaseBuffer(b); }
	if(BufferIsValid(v1)) ReleaseBuffer(v1); if(BufferIsValid(v2)) ReleaseBuffer(v2);
	LockBuffer(a, BUFFER_LOCK_UNLOCK); ReleaseBuffer(a);
	table_close(r, RowExclusiveLock); PG_RETURN_VOID();
}