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
PG_FUNCTION_INFO_V1(hio_blocker);
Datum hio_blocker(PG_FUNCTION_ARGS)
{
	Oid relid = PG_GETARG_OID(0);
	int32 ms = PG_GETARG_INT32(1);
	Relation rel = table_open(relid, AccessShareLock);
	Buffer buf = ReadBuffer(rel, 0);
	LockBuffer(buf, BUFFER_LOCK_EXCLUSIVE);
	pg_usleep((long) ms * 1000L);
	LockBuffer(buf, BUFFER_LOCK_UNLOCK);
	ReleaseBuffer(buf);
	table_close(rel, AccessShareLock);
	PG_RETURN_VOID();
}
PG_FUNCTION_INFO_V1(hio_stuffer);
Datum hio_stuffer(PG_FUNCTION_ARGS)
{
	Oid relid = PG_GETARG_OID(0);
	int32 bytes = PG_GETARG_INT32(1);
	Relation rel = table_open(relid, RowExclusiveLock);
	BlockNumber blk = RelationGetNumberOfBlocks(rel) - 1;
	Buffer buf = ReadBuffer(rel, blk);
	Page page;
	OffsetNumber off;
	char *raw;
	LockBuffer(buf, BUFFER_LOCK_EXCLUSIVE);
	page = BufferGetPage(buf);
	raw = (char *) palloc0(bytes);
	off = PageAddItem(page, (Item) raw, (Size) bytes, InvalidOffsetNumber, false, false);
	if (off != InvalidOffsetNumber) MarkBufferDirty(buf);
	LockBuffer(buf, BUFFER_LOCK_UNLOCK);
	ReleaseBuffer(buf);
	table_close(rel, RowExclusiveLock);
	PG_RETURN_BOOL(off != InvalidOffsetNumber);
}
PG_FUNCTION_INFO_V1(hio_fetcher);
Datum hio_fetcher(PG_FUNCTION_ARGS)
{
	Oid relid = PG_GETARG_OID(0);
	int32 len = PG_GETARG_INT32(1);
	Relation rel = table_open(relid, RowExclusiveLock);
	RelationSetTargetBlock(rel, InvalidBlockNumber);
	Buffer other = ReadBuffer(rel, 0);
	Buffer vm1 = InvalidBuffer;
	Buffer*vm2 = InvalidBuffer;
	Buffer buf = RelationGetBufferForTuple(rel, (Size) len, other, HEAP_INSERT_SKIP_FSM, NULL, &vm1, &vm2);
	if (buf != other) {
		LockBuffer(buf, BUFFER_LOCK_UNLOCK);
		ReleaseBuffer(buf);
	}
	if (BufferIsValid(vm1)) ReleaseBuffer(vm1);
	if (BufferIsValid(vm2)) ReleaseBuffer(vm2);
	LockBuffer(other, BUFFER_LOCK_UNLOCK);
	ReleaseBuffer(other);
	table_close(rel, RowExclusiveLock);
	PG_RETURN_VOID();
}