-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 3
-- Question Number : 3.3
-- Practical Title : Views, Indexing, Set Operators & Transaction Control
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- NOTE: INTERSECT and EXCEPT need MySQL 8.0.31 or later.
-- Check your version with the query below. Run this script as a
-- user who can create roles (for example root).
SELECT VERSION();

DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db;
USE library_db;

-- 1. Tables
CREATE TABLE Member (
    member_id INT PRIMARY KEY,
    name      VARCHAR(50) NOT NULL,
    phone     VARCHAR(15) NOT NULL UNIQUE
);
CREATE TABLE Book (
    book_id          INT PRIMARY KEY,
    title            VARCHAR(100) NOT NULL,
    author           VARCHAR(60)  NOT NULL,
    available_copies INT NOT NULL CHECK (available_copies >= 0)
);
CREATE TABLE Issue (
    issue_id    INT AUTO_INCREMENT PRIMARY KEY,
    book_id     INT  NOT NULL,
    member_id   INT  NOT NULL,
    issue_date  DATE NOT NULL,
    due_date    DATE NOT NULL,
    return_date DATE NULL,
    CHECK (due_date >= issue_date),
    FOREIGN KEY (book_id)   REFERENCES Book(book_id),
    FOREIGN KEY (member_id) REFERENCES Member(member_id)
);

-- 2. Sample data
INSERT INTO Member VALUES
(1,'Ritika','9000044441'), (2,'Nikhil','9000044442'), (3,'Simran','9000044443');

INSERT INTO Book VALUES
(1,'Database System Concepts','Silberschatz',3),
(2,'Java: The Complete Reference','Herbert Schildt',2),
(3,'Operating System Concepts','Galvin',1),
(4,'Computer Networks','Tanenbaum',2);

-- Extra generated books so that EXPLAIN shows a real difference
INSERT INTO Book (book_id, title, author, available_copies)
WITH RECURSIVE n (x) AS (
    SELECT 5 UNION ALL SELECT x + 1 FROM n WHERE x < 1000
)
SELECT x, CONCAT('Reference Book ', x), 'Various', 1 FROM n;

INSERT INTO Issue (book_id, member_id, issue_date, due_date, return_date) VALUES
(1,1,'2026-12-01','2026-12-15',NULL),
(2,2,'2026-12-05','2026-12-19',NULL),
(3,3,'2026-11-10','2026-11-24','2026-11-20'),
(1,2,'2026-11-01','2026-11-15','2026-11-14');

-- 3. View: books currently issued, with member details and due dates
CREATE VIEW Issued_Books_View AS
SELECT i.issue_id, b.title, m.name AS member_name, m.phone,
       i.issue_date, i.due_date
FROM Issue i
JOIN Book b   ON i.book_id = b.book_id
JOIN Member m ON i.member_id = m.member_id
WHERE i.return_date IS NULL;

SELECT * FROM Issued_Books_View;

-- 4. Indexing: compare the query plan BEFORE and AFTER
ANALYZE TABLE Book, Issue;
-- BEFORE: expect type = ALL (full table scan)
EXPLAIN SELECT * FROM Book  WHERE title = 'Reference Book 750';
EXPLAIN SELECT * FROM Issue WHERE due_date = '2026-12-15';

CREATE INDEX idx_book_title ON Book(title);
CREATE INDEX idx_issue_due  ON Issue(due_date);
ANALYZE TABLE Book, Issue;
-- AFTER: expect type = ref and the new index in the "key" column
EXPLAIN SELECT * FROM Book  WHERE title = 'Reference Book 750';
EXPLAIN SELECT * FROM Issue WHERE due_date = '2026-12-15';

-- 5. Set operators
-- UNION: members who borrowed book 1 or book 2
SELECT member_id FROM Issue WHERE book_id = 1
UNION
SELECT member_id FROM Issue WHERE book_id = 2;
-- INTERSECT: members who borrowed both book 1 and book 2
SELECT member_id FROM Issue WHERE book_id = 1
INTERSECT
SELECT member_id FROM Issue WHERE book_id = 2;
-- EXCEPT: members who borrowed book 1 but not book 2
SELECT member_id FROM Issue WHERE book_id = 1
EXCEPT
SELECT member_id FROM Issue WHERE book_id = 2;

-- 6. DCL: roles, GRANT and REVOKE
DROP ROLE IF EXISTS 'librarian_role', 'library_viewer_role';
CREATE ROLE 'librarian_role', 'library_viewer_role';

GRANT SELECT, INSERT, UPDATE ON library_db.Issue TO 'librarian_role';
GRANT SELECT, UPDATE         ON library_db.Book  TO 'librarian_role';
GRANT SELECT                 ON library_db.Member TO 'librarian_role';
GRANT SELECT ON library_db.Issued_Books_View TO 'library_viewer_role';

SHOW GRANTS FOR 'librarian_role';
REVOKE UPDATE ON library_db.Issue FROM 'librarian_role';
SHOW GRANTS FOR 'librarian_role';      -- UPDATE on Issue is gone
SHOW GRANTS FOR 'library_viewer_role';

-- 7. TCL: multi-step book issue
-- Case A: complete the issue with COMMIT
START TRANSACTION;          -- same as BEGIN
INSERT INTO Issue (book_id, member_id, issue_date, due_date)
VALUES (4,3,'2026-12-22','2027-01-05');
UPDATE Book SET available_copies = available_copies - 1 WHERE book_id = 4;
COMMIT;

SELECT * FROM Book WHERE book_id = 4;          -- copies: 2 -> 1
SELECT * FROM Issued_Books_View;

-- Case B: cancel the issue with ROLLBACK
BEGIN;
INSERT INTO Issue (book_id, member_id, issue_date, due_date)
VALUES (3,1,'2026-12-22','2027-01-05');
UPDATE Book SET available_copies = available_copies - 1 WHERE book_id = 3;
SELECT * FROM Book WHERE book_id = 3;          -- 0 inside transaction
ROLLBACK;

SELECT * FROM Book WHERE book_id = 3;          -- back to 1
SELECT * FROM Issue WHERE book_id = 3;         -- only the old record
