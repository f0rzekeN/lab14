-- ===== Commit 148 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS v21_148_stress CASCADE;
CREATE TABLE v21_148_stress (id integer);

CREATE OR REPLACE FUNCTION generate_massive_subxacts(num_loops integer)
RETURNS void AS $$
DECLARE
    i integer;
BEGIN
    FOR i IN 1..num_loops LOOP
        BEGIN
            INSERT INTO v21_148_stress VALUES (i);
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

BEGIN;
SELECT generate_massive_subxacts(2500);
COMMIT;

DROP FUNCTION generate_massive_subxacts(integer);
DROP TABLE IF EXISTS v21_148_stress CASCADE;

