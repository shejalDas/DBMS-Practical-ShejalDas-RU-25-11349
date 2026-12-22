-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 3
-- Question Number : 3.2
-- Practical Title : Retail Analytics Using Joins, Subqueries & Aggregates
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

DROP DATABASE IF EXISTS retail_db;
CREATE DATABASE retail_db;
USE retail_db;

-- 1. Tables
CREATE TABLE Customer (
    customer_id INT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    city        VARCHAR(40) NOT NULL
);
CREATE TABLE Product (
    product_id INT PRIMARY KEY,
    name       VARCHAR(50)   NOT NULL,
    category   VARCHAR(30)   NOT NULL,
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
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id)   REFERENCES Orders(order_id),
    FOREIGN KEY (product_id) REFERENCES Product(product_id)
);

-- 2. Sample data
INSERT INTO Customer VALUES
(1,'Ishita','Raipur'), (2,'Manish','Bhilai'), (3,'Pooja','Durg'),
(4,'Sameer','Raipur'), (5,'Tanya','Bilaspur');          -- Tanya has no order

INSERT INTO Product VALUES
(1,'Laptop','Electronics',45000), (2,'Headphones','Electronics',2000),
(3,'Office Chair','Furniture',5500), (4,'Notebook Pack','Stationery',250),
(5,'Study Table','Furniture',7000), (6,'Webcam','Electronics',1800); -- 5, 6 never ordered

INSERT INTO Orders VALUES
(101,1,'2026-09-05'), (102,2,'2026-09-18'), (103,3,'2026-10-02'),
(104,1,'2026-10-20'), (105,4,'2026-11-11'), (106,2,'2026-11-25');

INSERT INTO Order_Item VALUES
(101,1,1,45000), (101,2,1,2000), (102,4,10,250), (103,3,2,5500),
(104,2,2,2000),  (105,3,1,5500), (105,4,4,250),  (106,2,1,2000);

SELECT * FROM Customer;
SELECT * FROM Product;
SELECT * FROM Orders;
SELECT * FROM Order_Item;

-- 3. Customer-wise order totals (LEFT JOIN keeps customers with no order)
SELECT c.customer_id, c.name,
       COUNT(DISTINCT o.order_id) AS total_orders,
       COALESCE(SUM(i.quantity * i.unit_price), 0) AS total_spent
FROM Customer c
LEFT JOIN Orders o     ON c.customer_id = o.customer_id
LEFT JOIN Order_Item i ON o.order_id = i.order_id
GROUP BY c.customer_id, c.name
ORDER BY total_spent DESC;

-- 4. Products never ordered (LEFT JOIN + IS NULL)
SELECT p.product_id, p.name
FROM Product p
LEFT JOIN Order_Item i ON p.product_id = i.product_id
WHERE i.order_id IS NULL;

-- 5. Highest-value order (non-correlated subquery; shows ties too)
SELECT order_id, SUM(quantity * unit_price) AS order_value
FROM Order_Item
GROUP BY order_id
HAVING order_value = (
    SELECT MAX(v) FROM (SELECT SUM(quantity * unit_price) AS v
                        FROM Order_Item GROUP BY order_id) AS t
);

-- 6. Monthly revenue
SELECT DATE_FORMAT(o.order_date, '%Y-%m') AS order_month,
       SUM(i.quantity * i.unit_price) AS revenue
FROM Orders o
INNER JOIN Order_Item i ON o.order_id = i.order_id
GROUP BY order_month
ORDER BY order_month;

-- 7. Category-wise sales, only categories above 5000 (HAVING)
SELECT p.category,
       SUM(i.quantity) AS units_sold,
       SUM(i.quantity * i.unit_price) AS sales
FROM Product p
INNER JOIN Order_Item i ON p.product_id = i.product_id
GROUP BY p.category
HAVING sales > 5000
ORDER BY sales DESC;

-- 8. Customers spending above the average customer total
--    (average is taken over customers who have ordered)
SELECT c.name, SUM(i.quantity * i.unit_price) AS total_spent
FROM Customer c
INNER JOIN Orders o     ON c.customer_id = o.customer_id
INNER JOIN Order_Item i ON o.order_id = i.order_id
GROUP BY c.customer_id, c.name
HAVING total_spent > (
    SELECT AVG(t.total) FROM (
        SELECT SUM(i2.quantity * i2.unit_price) AS total
        FROM Orders o2 JOIN Order_Item i2 ON o2.order_id = i2.order_id
        GROUP BY o2.customer_id
    ) AS t
);

-- 9. Correlated subquery: latest order of every customer
SELECT c.name, o.order_id, o.order_date
FROM Orders o
JOIN Customer c ON o.customer_id = c.customer_id
WHERE o.order_date = (SELECT MAX(o2.order_date) FROM Orders o2
                      WHERE o2.customer_id = o.customer_id)
ORDER BY c.name;
