-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 5
-- Question Number : 5.2
-- Practical Title : Automated Audit Trail Using Triggers
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- Run this script as an administrator (for example root), because
-- it creates roles and users. The passwords are for practice only.

DROP DATABASE IF EXISTS audit_db;
CREATE DATABASE audit_db;
USE audit_db;

CREATE TABLE Product (
    product_id INT PRIMARY KEY,
    name       VARCHAR(50)   NOT NULL,
    stock      INT           NOT NULL CHECK (stock >= 0),
    price      DECIMAL(10,2) NOT NULL CHECK (price > 0)
);

-- No foreign key here: audit rows must remain after a product is deleted
CREATE TABLE Product_Audit (
    audit_id   INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    operation  ENUM('UPDATE','DELETE') NOT NULL,
    old_stock  INT,
    new_stock  INT,
    old_price  DECIMAL(10,2),
    new_price  DECIMAL(10,2),
    changed_by VARCHAR(100) NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Triggers. MySQL needs one trigger per event.
-- USER() gives the logged-in user; CURRENT_USER() inside a trigger
-- would give the trigger's owner instead.
DELIMITER $$
CREATE TRIGGER trg_product_update
AFTER UPDATE ON Product
FOR EACH ROW
BEGIN
    IF OLD.stock <> NEW.stock OR OLD.price <> NEW.price THEN
        INSERT INTO Product_Audit
            (product_id, operation, old_stock, new_stock, old_price, new_price, changed_by)
        VALUES
            (OLD.product_id, 'UPDATE', OLD.stock, NEW.stock, OLD.price, NEW.price, USER());
    END IF;
END$$

CREATE TRIGGER trg_product_delete
AFTER DELETE ON Product
FOR EACH ROW
BEGIN
    INSERT INTO Product_Audit
        (product_id, operation, old_stock, new_stock, old_price, new_price, changed_by)
    VALUES
        (OLD.product_id, 'DELETE', OLD.stock, NULL, OLD.price, NULL, USER());
END$$
DELIMITER ;

INSERT INTO Product VALUES
(1,'Monitor',15,9000), (2,'Router',25,1800), (3,'Printer',8,11000);

-- Test the triggers
UPDATE Product SET stock = 12 WHERE product_id = 1;
UPDATE Product SET price = 1950 WHERE product_id = 2;
UPDATE Product SET name = 'Laser Printer' WHERE product_id = 3; -- not audited
DELETE FROM Product WHERE product_id = 3;

SELECT * FROM Product;
SELECT * FROM Product_Audit;

-- Roles with least privilege
DROP ROLE IF EXISTS 'shop_admin', 'inventory_manager', 'readonly_auditor';
CREATE ROLE 'shop_admin', 'inventory_manager', 'readonly_auditor';

GRANT ALL PRIVILEGES ON audit_db.* TO 'shop_admin';
GRANT SELECT, UPDATE (stock, price) ON audit_db.Product TO 'inventory_manager';
GRANT SELECT ON audit_db.Product       TO 'readonly_auditor';
GRANT SELECT ON audit_db.Product_Audit TO 'readonly_auditor';

-- Demo users
DROP USER IF EXISTS 'demo_admin'@'localhost', 'demo_manager'@'localhost',
                    'demo_auditor'@'localhost';
CREATE USER 'demo_admin'@'localhost'   IDENTIFIED BY 'Demo@Admin123';
CREATE USER 'demo_manager'@'localhost' IDENTIFIED BY 'Demo@Manager123';
CREATE USER 'demo_auditor'@'localhost' IDENTIFIED BY 'Demo@Auditor123';

GRANT 'shop_admin'        TO 'demo_admin'@'localhost';
GRANT 'inventory_manager' TO 'demo_manager'@'localhost';
GRANT 'readonly_auditor'  TO 'demo_auditor'@'localhost';
SET DEFAULT ROLE ALL TO 'demo_admin'@'localhost', 'demo_manager'@'localhost',
                        'demo_auditor'@'localhost';

SHOW GRANTS FOR 'shop_admin';
SHOW GRANTS FOR 'inventory_manager';
SHOW GRANTS FOR 'readonly_auditor';

-- ------------------------------------------------------------
-- PERMITTED / DENIED TESTS
-- Make a new Workbench connection for each user, then run the
-- lines one at a time (remove the leading "-- ").
--
-- As demo_manager:
-- UPDATE audit_db.Product SET stock = 30 WHERE product_id = 2;   -- permitted
-- DELETE FROM audit_db.Product WHERE product_id = 2;             -- denied (1142)
-- UPDATE audit_db.Product SET name = 'X' WHERE product_id = 2;   -- denied (1143)
-- SELECT * FROM audit_db.Product_Audit;                          -- denied (1142)
--
-- As demo_auditor:
-- SELECT * FROM audit_db.Product_Audit;                          -- permitted
-- UPDATE audit_db.Product SET stock = 0 WHERE product_id = 2;    -- denied (1142)
--
-- As demo_admin:
-- UPDATE audit_db.Product SET price = 9500 WHERE product_id = 1; -- permitted
--
-- Finally, as root, verify that changed_by shows the demo users:
-- SELECT * FROM audit_db.Product_Audit ORDER BY audit_id;
-- ------------------------------------------------------------
