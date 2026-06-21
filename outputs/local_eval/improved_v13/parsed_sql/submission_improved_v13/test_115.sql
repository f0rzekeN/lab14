-- ===== Commit 115 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS probe_115_visible CASCADE;
CREATE TABLE probe_115_visible (id integer primary key, payload text);
INSERT INTO probe_115_visible SELECT g, repeat('v', 100) FROM generate_series(1, 20) AS g;

CHECKPOINT;
VACUUM (FREEZE) probe_115_visible;

UPDATE probe_115_visible SET payload = repeat('u', 100) WHERE id <= 5;
VACUUM probe_115_visible;

SELECT count(*) FROM probe_115_visible;

DROP TABLE IF EXISTS probe_115_visible CASCADE;

