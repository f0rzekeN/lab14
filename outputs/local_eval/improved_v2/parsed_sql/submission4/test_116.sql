-- ===== Commit 116 =====
-- Source:  - 

-- --- Test Case 1 ---
-- pg_proc function_parse_error_transpose with ActivePortal active (992/994/997):
-- the bad function body errors at CREATE time (harmless under ON_ERROR_STOP=0)
CREATE FUNCTION b116f() RETURNS int LANGUAGE sql AS $b$ SELECT undefined_col_xyz $b$;

