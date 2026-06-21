-- ===== Commit 121 =====
-- Source:  - 

-- --- Test Case 1 ---
DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

CREATE TABLE test_self_fk (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk PRIMARY KEY (id),
    CONSTRAINT fk_self FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
) PARTITION BY RANGE (id);

CREATE TABLE test_self_fk_p1 PARTITION OF test_self_fk FOR VALUES FROM (1) TO (100);
CREATE TABLE test_self_fk_p2 PARTITION OF test_self_fk FOR VALUES FROM (100) TO (200);

CREATE TABLE test_self_fk_p3 (
    id INT,
    parent_id INT,
    CONSTRAINT pk_test_self_fk_p3 PRIMARY KEY (id),
    CONSTRAINT fk_self_p3 FOREIGN KEY (parent_id) REFERENCES test_self_fk(id)
);

ALTER TABLE test_self_fk ATTACH PARTITION test_self_fk_p3 FOR VALUES FROM (200) TO (300);
ALTER TABLE test_self_fk DETACH PARTITION test_self_fk_p3;

DROP TABLE IF EXISTS test_self_fk CASCADE;
DROP TABLE IF EXISTS test_self_fk_p3 CASCADE;

