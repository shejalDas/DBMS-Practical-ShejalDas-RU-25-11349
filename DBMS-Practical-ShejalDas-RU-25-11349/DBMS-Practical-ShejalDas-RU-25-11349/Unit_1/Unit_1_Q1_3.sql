-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 1
-- Question Number : 1.3
-- Practical Title : DBMS Selection & Data Management Case Study
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- CASE: An online store keeps customer, product, order and
-- payment information in separate files.
--
-- A. PROBLEMS WITH SEPARATE FILES
-- 1. Redundancy          : customer and product details are repeated.
-- 2. Inconsistent update : one copy changes, other copies stay old.
-- 3. Poor access control : anyone who opens a file sees every column.
-- 4. Simultaneous update : two users save the same file and one
--                          change overwrites the other.
--
-- B. RECOMMENDATION: a RELATIONAL DBMS (MySQL 8.0, InnoDB)
-- Justification: the data is structured and related; orders and
-- payments need ACID transactions; foreign keys keep references
-- valid; roles control access; row locking handles many users.
--
-- C. HIGH-LEVEL STRUCTURE
-- Customer 1---M Orders 1---M Order_Item M---1 Product
-- Orders   1---M Payment
-- ------------------------------------------------------------

DROP DATABASE IF EXISTS store_case_db;
CREATE DATABASE store_case_db;
USE store_case_db;

-- 1. A flat "file-like" table to show the problems
CREATE TABLE Flat_Order_File (
    order_id       INT,
    customer_name  VARCHAR(50),
    customer_phone VARCHAR(15),
    product_name   VARCHAR(50),
    product_price  DECIMAL(10,2),
    payment_mode   VARCHAR(20)
);

INSERT INTO Flat_Order_File VALUES
(101,'Kavya Singh','9000011111','Keyboard',700,'UPI'),
(101,'Kavya Singh','9000011111','Mouse',350,'UPI'),
(102,'Kavya Singh','9000011111','USB Drive',450,'Card');

-- Redundancy: same customer details stored again and again
SELECT customer_name, customer_phone, COUNT(*) AS times_repeated
FROM Flat_Order_File
GROUP BY customer_name, customer_phone;

-- Workbench safe update mode blocks updates on non-key columns
SET SQL_SAFE_UPDATES = 0;

-- Inconsistency: only one row is updated
UPDATE Flat_Order_File SET customer_phone = '9000022222'
WHERE order_id = 102;
SET SQL_SAFE_UPDATES = 1;

SELECT customer_name, COUNT(DISTINCT customer_phone) AS different_phone_numbers
FROM Flat_Order_File
GROUP BY customer_name;

-- 2. Improved relational structure
CREATE TABLE Customer (
    customer_id INT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    phone       VARCHAR(15) NOT NULL UNIQUE,
    email       VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE Product (
    product_id INT PRIMARY KEY,
    name       VARCHAR(50)   NOT NULL,
    price      DECIMAL(10,2) NOT NULL CHECK (price > 0),
    stock      INT           NOT NULL CHECK (stock >= 0)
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
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0), -- price at time of sale
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id)   REFERENCES Orders(order_id),
    FOREIGN KEY (product_id) REFERENCES Product(product_id)
);

CREATE TABLE Payment (
    payment_id INT PRIMARY KEY,
    order_id   INT NOT NULL,
    amount     DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    mode       ENUM('UPI','Card','Cash') NOT NULL,
    paid_on    DATE NOT NULL,
    FOREIGN KEY (order_id) REFERENCES Orders(order_id)
);

INSERT INTO Customer VALUES
(1,'Kavya Singh','9000022222','kavya@example.com'),
(2,'Aditya Jain','9000033333','aditya@example.com');

INSERT INTO Product VALUES
(1,'Keyboard',700,20),
(2,'Mouse',350,35),
(3,'USB Drive',450,1);

INSERT INTO Orders VALUES (101,1,'2026-12-01'), (102,1,'2026-12-03'), (103,2,'2026-12-04');

INSERT INTO Order_Item VALUES
(101,1,1,700), (101,2,1,350), (102,3,1,450), (103,2,2,350);

INSERT INTO Payment VALUES
(1,101,1050,'UPI','2026-12-01'),
(2,102,450,'Card','2026-12-03'),
(3,103,700,'Cash','2026-12-04');

-- 3. Access control: a view hides phone and email
CREATE VIEW Public_Order_View AS
SELECT o.order_id, o.order_date, c.name AS customer_name
FROM Orders o JOIN Customer c ON o.customer_id = c.customer_id;

SELECT * FROM Public_Order_View;

DROP ROLE IF EXISTS 'store_clerk_role';
CREATE ROLE 'store_clerk_role';
GRANT SELECT ON store_case_db.Public_Order_View TO 'store_clerk_role';
SHOW GRANTS FOR 'store_clerk_role';

-- 4. Simultaneous updates: lock the row, then change it
START TRANSACTION;
SELECT stock FROM Product WHERE product_id = 3 FOR UPDATE; -- others must wait
UPDATE Product SET stock = stock - 1 WHERE product_id = 3 AND stock >= 1;
COMMIT;
SELECT product_id, name, stock FROM Product WHERE product_id = 3;

-- ------------------------------------------------------------
-- D. CLASSIFICATION OF EXAMPLES
-- Operational data : actual business records (customers, orders, payments)
-- Metadata         : data about data (column type, nullability, keys)
-- Schema info      : the structure (table names and constraints)
-- ------------------------------------------------------------

-- Operational data
SELECT o.order_id, c.name, p.name AS product, i.quantity, i.unit_price
FROM Orders o
JOIN Customer c   ON o.customer_id = c.customer_id
JOIN Order_Item i ON o.order_id = i.order_id
JOIN Product p    ON i.product_id = p.product_id
ORDER BY o.order_id;

-- Metadata
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE, COLUMN_KEY
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'store_case_db' AND TABLE_NAME IN ('Customer','Product')
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Schema information
SELECT TABLE_NAME, CONSTRAINT_NAME, CONSTRAINT_TYPE
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'store_case_db'
ORDER BY TABLE_NAME, CONSTRAINT_TYPE;
