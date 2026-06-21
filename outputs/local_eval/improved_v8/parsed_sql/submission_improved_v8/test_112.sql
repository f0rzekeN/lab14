-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_vac_perm CASCADE;
CREATE TABLE test_vac_perm (id INT);

DROP ROLE IF EXISTS vac_test_user;
CREATE ROLE vac_test_user LOGIN;

SELECT set_config('role', 'vac_test_user', false);

VACUUM pg_database;
VACUUM pg_class;
VACUUM test_vac_perm;

ANALYZE pg_database;
ANALYZE pg_class;
ANALYZE test_vac_perm;

SELECT set_config('role', 'none', false);
DROP TABLE test_vac_perm CASCADE;
DROP ROLE vac_test_user;

