-- ===== Commit 125 =====
-- Source:  - 

-- --- Test Case 1 ---
-- heapam heap_delete recheck: delete tuple on all-visible page
CREATE TABLE b125d(a int);
INSERT INTO b125d VALUES (1),(2),(3);
VACUUM b125d;
DELETE FROM b125d WHERE a = 1;
DROP TABLE b125d;

