-- ===== Commit 120 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Initialization
CREATE TABLE primary_records (col_alpha INT, col_beta INT);
CREATE TABLE secondary_audit (audit_id INT, audit_code INT);
CREATE VIEW vw_primary_entry AS SELECT * FROM primary_records;
CREATE RULE rule_audit_sync AS ON INSERT TO vw_primary_entry DO ALSO INSERT INTO secondary_audit VALUES (DEFAULT, DEFAULT);
-- Action: Insert multiple records using VALUES into the view to fire the DO ALSO rule
INSERT INTO vw_primary_entry VALUES (10, 20), (DEFAULT, 30);
-- Cleanup
DROP TABLE primary_records CASCADE;
DROP TABLE secondary_audit CASCADE;
DROP VIEW vw_primary_entry CASCADE;

-- --- Test Case 2 ---
CREATE TABLE inventory_stock (item_key int, stock_qty int DEFAULT 50);
CREATE VIEW vw_active_inventory AS SELECT item_key, stock_qty FROM inventory_stock;
INSERT INTO vw_active_inventory (item_key, stock_qty) VALUES (101, DEFAULT), (102, 999), (103, DEFAULT);
DROP TABLE inventory_stock CASCADE;
DROP VIEW vw_active_inventory CASCADE;

