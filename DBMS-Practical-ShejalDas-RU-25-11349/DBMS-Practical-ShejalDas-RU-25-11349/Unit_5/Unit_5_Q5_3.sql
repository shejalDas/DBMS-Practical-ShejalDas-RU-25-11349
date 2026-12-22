-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 5
-- Question Number : 5.3
-- Practical Title : Database Backup, Recovery & Relational-to-NoSQL Mapping
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- ADAPTATION: the question names pg_dump / pg_restore, which are
-- PostgreSQL tools. In MySQL 8.0 the equivalents are:
--   backup  -> mysqldump   (logical backup)
--   restore -> mysql client
--
-- ORDER OF WORK
--   1. Run this whole script.
--   2. Do the backup and restore (commands in section 3).
--   3. Run:  CALL ecommerce_db.verify_restore();
-- ------------------------------------------------------------

DROP DATABASE IF EXISTS ecommerce_restore_db;
DROP DATABASE IF EXISTS ecommerce_db;
CREATE DATABASE ecommerce_db;
USE ecommerce_db;

-- 1. Tables and data
CREATE TABLE Customer (
    customer_id INT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    city        VARCHAR(40) NOT NULL
);
CREATE TABLE Product (
    product_id INT PRIMARY KEY,
    name       VARCHAR(50)   NOT NULL,
    price      DECIMAL(10,2) NOT NULL CHECK (price > 0)
);
CREATE TABLE Orders (
    order_id    INT PRIMARY KEY,
    customer_id INT  NOT NULL,
    order_date  DATE NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id)
);
CREATE TABLE Order_Item (
    order_id   INT NOT NULL,
    product_id INT NOT NULL,
    quantity   INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id)   REFERENCES Orders(order_id),
    FOREIGN KEY (product_id) REFERENCES Product(product_id)
);

INSERT INTO Customer VALUES (1,'Kiran','Raipur'), (2,'Mohit','Bhilai');
INSERT INTO Product VALUES (1,'Backpack',1200), (2,'Water Bottle',300), (3,'Lamp',850);
INSERT INTO Orders VALUES (501,1,'2026-12-01'), (502,2,'2026-12-08'), (503,1,'2026-12-15');
INSERT INTO Order_Item VALUES
(501,1,1,1200), (501,2,2,300), (502,3,1,850), (503,2,1,300);

-- 2. Results BEFORE backup
CREATE VIEW Record_Count AS
SELECT 'Customer' AS table_name, COUNT(*) AS total FROM Customer
UNION ALL SELECT 'Product',    COUNT(*) FROM Product
UNION ALL SELECT 'Orders',     COUNT(*) FROM Orders
UNION ALL SELECT 'Order_Item', COUNT(*) FROM Order_Item;

SELECT * FROM Record_Count;

SELECT o.order_id, SUM(i.quantity * i.unit_price) AS order_total
FROM Orders o JOIN Order_Item i USING (order_id)
GROUP BY o.order_id ORDER BY o.order_id;

-- ------------------------------------------------------------
-- 3. BACKUP AND RESTORE
-- Run in Command Prompt, NOT inside Workbench. If the command is
-- not found, first open the MySQL Server "bin" folder.
--
-- Backup:
--   mysqldump -u root -p --single-transaction --result-file=ecommerce_backup.sql ecommerce_db
-- Create the separate database:
--   mysql -u root -p -e "CREATE DATABASE ecommerce_restore_db"
-- Restore:
--   mysql -u root -p ecommerce_restore_db -e "source ecommerce_backup.sql"
--
-- Workbench alternative: Server > Data Export (ecommerce_db,
-- Self-Contained File), then create ecommerce_restore_db and use
-- Server > Data Import with it as the Default Target Schema.
-- ------------------------------------------------------------

-- 4. Verification procedure: compare original and restored data
DELIMITER $$
CREATE PROCEDURE verify_restore()
BEGIN
    IF (SELECT COUNT(*) FROM information_schema.TABLES
        WHERE TABLE_SCHEMA = 'ecommerce_restore_db' AND TABLE_TYPE = 'BASE TABLE') < 4 THEN
        SELECT 'Restore the backup first (see section 3)' AS status;
    ELSE
        SELECT o.table_name, o.total AS original_rows, r.total AS restored_rows,
               IF(o.total = r.total, 'MATCH', 'MISMATCH') AS result
        FROM ecommerce_db.Record_Count o
        JOIN (
            SELECT 'Customer' AS table_name, COUNT(*) AS total FROM ecommerce_restore_db.Customer
            UNION ALL SELECT 'Product',    COUNT(*) FROM ecommerce_restore_db.Product
            UNION ALL SELECT 'Orders',     COUNT(*) FROM ecommerce_restore_db.Orders
            UNION ALL SELECT 'Order_Item', COUNT(*) FROM ecommerce_restore_db.Order_Item
        ) r ON o.table_name = r.table_name;

        SELECT 'original' AS source, order_id, SUM(quantity * unit_price) AS order_total
        FROM ecommerce_db.Order_Item GROUP BY order_id
        UNION ALL
        SELECT 'restored', order_id, SUM(quantity * unit_price)
        FROM ecommerce_restore_db.Order_Item GROUP BY order_id
        ORDER BY order_id, source;
    END IF;
END$$
DELIMITER ;

-- ------------------------------------------------------------
-- 5. MongoDB DOCUMENT DESIGN (example document for order 501)
-- {
--   "_id": 501,
--   "order_date": "2026-12-01",
--   "customer": { "customer_id": 1, "name": "Kiran", "city": "Raipur" },
--   "items": [
--     { "product_id": 1, "name": "Backpack",     "quantity": 1, "unit_price": 1200 },
--     { "product_id": 2, "name": "Water Bottle", "quantity": 2, "unit_price": 300 }
--   ],
--   "order_total": 1800
-- }
--
-- EMBEDDED
--   items      : always read with the order and limited in number.
--   name, price in items, customer name and city : a snapshot
--                of the details at the time of the order.
-- REFERENCED
--   customer_id and product_id point to separate "customers" and
--   "products" collections, which hold the latest details and are
--   shared by many orders.
-- ------------------------------------------------------------

-- The same documents generated from the relational data
SELECT JSON_PRETTY(JSON_OBJECT(
    '_id', o.order_id,
    'order_date', o.order_date,
    'customer', JSON_OBJECT('customer_id', c.customer_id, 'name', c.name, 'city', c.city),
    'items', JSON_ARRAYAGG(JSON_OBJECT('product_id', p.product_id, 'name', p.name,
                                       'quantity', i.quantity, 'unit_price', i.unit_price)),
    'order_total', SUM(i.quantity * i.unit_price)
)) AS order_document
FROM Orders o
JOIN Customer c   ON o.customer_id = c.customer_id
JOIN Order_Item i ON o.order_id = i.order_id
JOIN Product p    ON i.product_id = p.product_id
GROUP BY o.order_id, o.order_date, c.customer_id, c.name, c.city
ORDER BY o.order_id;
