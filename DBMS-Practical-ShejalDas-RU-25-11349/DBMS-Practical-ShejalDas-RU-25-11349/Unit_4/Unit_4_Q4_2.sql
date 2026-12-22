-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 4
-- Question Number : 4.2
-- Practical Title : Normalization Case Study: 1NF to BCNF
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- GIVEN: Order_ID, Order_Date, Customer_ID, Customer_Name,
--        Customer_City, Product_ID, Product_Name, Unit_Price,
--        Quantity
--
-- FUNCTIONAL DEPENDENCIES (assumption: a product has one fixed price)
-- FD1: Order_ID             -> Order_Date, Customer_ID
-- FD2: Customer_ID          -> Customer_Name, Customer_City
-- FD3: Product_ID           -> Product_Name, Unit_Price
-- FD4: (Order_ID,Product_ID)-> Quantity
--
-- CANDIDATE KEY
-- (Order_ID, Product_ID)+ = all nine attributes.
-- Neither Order_ID+ nor Product_ID+ alone gives all attributes,
-- so (Order_ID, Product_ID) is minimal. Neither appears on the
-- right side of any FD, so it is the only candidate key.
-- ------------------------------------------------------------

DROP DATABASE IF EXISTS normalization_db;
CREATE DATABASE normalization_db;
USE normalization_db;

-- ================= UNNORMALIZED FORM ========================
-- Products and quantities are lists in one cell (not atomic)
CREATE TABLE Order_UNF (
    order_id INT PRIMARY KEY,
    customer_name VARCHAR(50),
    product_list  VARCHAR(100),
    quantity_list VARCHAR(30)
);
INSERT INTO Order_UNF VALUES
(1001,'Arjun','Pen, Notebook','10, 2'),
(1002,'Bhavna','Pen','5');
SELECT * FROM Order_UNF;

-- ================= 1NF: atomic values =======================
CREATE TABLE Order_1NF (
    order_id      INT NOT NULL,
    order_date    DATE NOT NULL,
    customer_id   INT NOT NULL,
    customer_name VARCHAR(50) NOT NULL,
    customer_city VARCHAR(40) NOT NULL,
    product_id    INT NOT NULL,
    product_name  VARCHAR(50) NOT NULL,
    unit_price    DECIMAL(8,2) NOT NULL,
    quantity      INT NOT NULL,
    PRIMARY KEY (order_id, product_id)
);
INSERT INTO Order_1NF VALUES
(1001,'2026-12-01',1,'Arjun','Raipur',11,'Pen',10,10),
(1001,'2026-12-01',1,'Arjun','Raipur',12,'Notebook',50,2),
(1002,'2026-12-03',2,'Bhavna','Bhilai',11,'Pen',10,5),
(1003,'2026-12-05',1,'Arjun','Raipur',13,'File',30,4);
SELECT * FROM Order_1NF;

-- ================= ANOMALIES ================================
-- Update anomaly: changing one row leaves two cities for Arjun
START TRANSACTION;
UPDATE Order_1NF SET customer_city = 'Durg'
WHERE order_id = 1003 AND product_id = 13;
SELECT customer_id, COUNT(DISTINCT customer_city) AS cities
FROM Order_1NF GROUP BY customer_id;
ROLLBACK;

-- Deletion anomaly: deleting order 1003 also loses product 'File'
START TRANSACTION;
DELETE FROM Order_1NF WHERE order_id = 1003 AND product_id = 13;
SELECT COUNT(*) AS file_product_rows FROM Order_1NF WHERE product_id = 13;
ROLLBACK;

-- Insertion anomaly: a new product cannot be stored without an
-- order, because order_id is part of the primary key.
DELIMITER $$
CREATE PROCEDURE show_insert_anomaly()
BEGIN
    DECLARE v_msg TEXT DEFAULT 'WARNING: insert was accepted';
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
    INSERT INTO Order_1NF (order_id, product_id, product_name, unit_price)
    VALUES (NULL, 14, 'Marker', 25);
    SELECT v_msg AS insertion_anomaly_result;
END$$
DELIMITER ;
CALL show_insert_anomaly();

-- ================= 2NF: remove partial dependencies ==========
-- order_id -> order/customer data, product_id -> product data
CREATE TABLE Order_2NF AS
SELECT DISTINCT order_id, order_date, customer_id, customer_name, customer_city
FROM Order_1NF;
ALTER TABLE Order_2NF ADD PRIMARY KEY (order_id);

CREATE TABLE Product (PRIMARY KEY (product_id)) AS
SELECT DISTINCT product_id, product_name, unit_price FROM Order_1NF;

CREATE TABLE Order_Line (PRIMARY KEY (order_id, product_id)) AS
SELECT order_id, product_id, quantity FROM Order_1NF;

SELECT * FROM Order_2NF;
SELECT * FROM Product;
SELECT * FROM Order_Line;

-- ================= 3NF: remove transitive dependency =========
-- order_id -> customer_id -> customer_name, customer_city
CREATE TABLE Customer (PRIMARY KEY (customer_id)) AS
SELECT DISTINCT customer_id, customer_name, customer_city FROM Order_2NF;

CREATE TABLE Orders (PRIMARY KEY (order_id)) AS
SELECT order_id, order_date, customer_id FROM Order_2NF;

ALTER TABLE Orders ADD FOREIGN KEY (customer_id) REFERENCES Customer(customer_id);
ALTER TABLE Order_Line
    ADD FOREIGN KEY (order_id)   REFERENCES Orders(order_id),
    ADD FOREIGN KEY (product_id) REFERENCES Product(product_id);

SELECT * FROM Customer;
SELECT * FROM Orders;

-- ------------------------------------------------------------
-- BCNF CHECK
-- Table       FD                              Determinant a key?
-- Customer    customer_id -> name, city       Yes (PK)
-- Orders      order_id -> date, customer_id   Yes (PK)
-- Product     product_id -> name, price       Yes (PK)
-- Order_Line  (order_id,product_id) -> qty    Yes (PK)
-- Every determinant is a key, so all tables are already in BCNF.
-- No further decomposition is needed.
--
-- LOSSLESS JOIN
-- Each split shares an attribute that is the key of one side
-- (customer_id, order_id, product_id), so joining the tables
-- gives back exactly the original rows.
--
-- DEPENDENCY PRESERVATION
-- FD1 is inside Orders, FD2 in Customer, FD3 in Product and
-- FD4 in Order_Line, so every FD can be enforced without a join.
-- ------------------------------------------------------------

-- Proof of lossless join: both results must be EMPTY
CREATE VIEW Rebuilt AS
SELECT o.order_id, o.order_date, c.customer_id, c.customer_name,
       c.customer_city, p.product_id, p.product_name, p.unit_price, l.quantity
FROM Order_Line l
JOIN Orders o   ON l.order_id = o.order_id
JOIN Customer c ON o.customer_id = c.customer_id
JOIN Product p  ON l.product_id = p.product_id;

SELECT * FROM Order_1NF EXCEPT SELECT * FROM Rebuilt;   -- missing rows
SELECT * FROM Rebuilt EXCEPT SELECT * FROM Order_1NF;   -- extra rows
SELECT * FROM Rebuilt ORDER BY order_id, product_id;
