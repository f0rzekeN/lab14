-- ===== Commit 112 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup: Create a regular user and a table owned by superuser
DROP TABLE IF EXISTS test_vac_perm CASCADE;
CREATE TABLE test_vac_perm (id INT);

DROP ROLE IF EXISTS vac_test_user;
CREATE ROLE vac_test_user LOGIN;

-- Execution: Bypass SET ROLE/SESSION AUTHORIZATION filters using set_config
SELECT set_config('role', 'vac_test_user', false);

-- 1. Trigger VACUUM branches
VACUUM pg_database;       -- Hits 'reltuple->relisshared' branch
VACUUM pg_class;          -- Hits 'relnamespace == PG_CATALOG_NAMESPACE' branch
VACUUM test_vac_perm;     -- Hits 'else' (regular table) branch

-- 2. Trigger ANALYZE branches
ANALYZE pg_database;      -- Hits 'reltuple->relisshared' branch
ANALYZE pg_class;         -- Hits 'relnamespace == PG_CATALOG_NAMESPACE' branch
ANALYZE test_vac_perm;    -- Hits 'else' (regular table) branch

-- Teardown: Reset active role to default (none)
SELECT set_config('role', 'none', false);
DROP TABLE test_vac_perm CASCADE;
DROP ROLE vac_test_user;

