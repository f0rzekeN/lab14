#include "postgres.h"
#include "fmgr.h"
#include "access/multixact.h"
#include "access/transam.h"
PG_MODULE_MAGIC;
PG_FUNCTION_INFO_V1(finlab_mx111_force);
Datum finlab_mx111_force(PG_FUNCTION_ARGS) {
    TransactionId xid = GetCurrentTransactionId();
    MultiXactMember members[2];
    members[0].xid = xid;
    members[0].status = MultiXactStatusUpdate;
    members[1].xid = xid + 1;
    members[1].status = MultiXactStatusNoKeyUpdate;
    (void) MultiXactIdCreateFromMembers(2, members);
    PG_RETURN_VOID();
}