-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 2
-- Question Number : 2.3
-- Practical Title : Relational Algebra Query Workbench
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- SYMBOLS: σ selection, π projection, ⋈ natural join,
--          ∪ union, − difference, ÷ division
-- Relational algebra cannot run directly in MySQL, so each
-- expression is written as a comment with its SQL equivalent.
-- DISTINCT is used because algebra results contain no duplicates.
-- ------------------------------------------------------------

DROP DATABASE IF EXISTS algebra_db;
CREATE DATABASE algebra_db;
USE algebra_db;

CREATE TABLE DEPARTMENT (
    Dept_ID   INT PRIMARY KEY,
    Dept_Name VARCHAR(40) NOT NULL UNIQUE
);
CREATE TABLE STUDENT (
    Student_ID INT PRIMARY KEY,
    Name       VARCHAR(40) NOT NULL,
    Dept_ID    INT NOT NULL,
    FOREIGN KEY (Dept_ID) REFERENCES DEPARTMENT(Dept_ID)
);
CREATE TABLE COURSE (
    Course_ID INT PRIMARY KEY,
    Title     VARCHAR(40) NOT NULL,
    Dept_ID   INT NOT NULL,
    FOREIGN KEY (Dept_ID) REFERENCES DEPARTMENT(Dept_ID)
);
CREATE TABLE ENROLLMENT (
    Student_ID INT NOT NULL,
    Course_ID  INT NOT NULL,
    Grade      CHAR(2),
    PRIMARY KEY (Student_ID, Course_ID),
    FOREIGN KEY (Student_ID) REFERENCES STUDENT(Student_ID),
    FOREIGN KEY (Course_ID)  REFERENCES COURSE(Course_ID)
);

INSERT INTO DEPARTMENT VALUES (1,'Data Science'), (2,'Mathematics');
INSERT INTO STUDENT VALUES (1,'Asha',1), (2,'Bharat',1), (3,'Charu',1), (4,'Dev',2);
INSERT INTO COURSE VALUES
(101,'DBMS',1), (102,'Python',1), (103,'Statistics',2), (104,'Topology',2);
INSERT INTO ENROLLMENT VALUES
(1,101,'A'), (1,102,'A'), (2,101,'B'), (3,102,'A'), (3,103,'B'), (4,103,'A');

SELECT * FROM DEPARTMENT;
SELECT * FROM STUDENT;
SELECT * FROM COURSE;
SELECT * FROM ENROLLMENT;

-- ============================================================
-- Q1. Students of the Data Science department
-- π Student_ID,Name (σ Dept_Name='Data Science' (STUDENT ⋈ DEPARTMENT))
-- ============================================================
-- Intermediate 1: selection
SELECT * FROM DEPARTMENT WHERE Dept_Name = 'Data Science';
-- Intermediate 2: join
SELECT * FROM STUDENT NATURAL JOIN DEPARTMENT;
-- Final
SELECT DISTINCT Student_ID, Name
FROM STUDENT NATURAL JOIN DEPARTMENT
WHERE Dept_Name = 'Data Science';

-- ============================================================
-- Q2. Students enrolled in the course 'DBMS'
-- π Student_ID,Name (STUDENT ⋈ (ENROLLMENT ⋈
--                    π Course_ID (σ Title='DBMS' (COURSE))))
-- ============================================================
-- Intermediate 1
SELECT Course_ID FROM COURSE WHERE Title = 'DBMS';
-- Intermediate 2
SELECT e.* FROM ENROLLMENT e
JOIN (SELECT Course_ID FROM COURSE WHERE Title = 'DBMS') c USING (Course_ID);
-- Final
SELECT DISTINCT s.Student_ID, s.Name
FROM STUDENT s
JOIN ENROLLMENT e USING (Student_ID)
JOIN COURSE c ON e.Course_ID = c.Course_ID
WHERE c.Title = 'DBMS';

-- ============================================================
-- Q3. Courses with no enrolments
-- (π Course_ID (COURSE) − π Course_ID (ENROLLMENT)) ⋈ COURSE
-- ============================================================
-- Intermediate 1: all courses
SELECT Course_ID FROM COURSE;
-- Intermediate 2: courses that have enrolments
SELECT DISTINCT Course_ID FROM ENROLLMENT;
-- Intermediate 3: difference (EXCEPT needs MySQL 8.0.31 or later)
SELECT Course_ID FROM COURSE
EXCEPT
SELECT Course_ID FROM ENROLLMENT;
-- Final
SELECT * FROM COURSE
WHERE Course_ID IN (SELECT Course_ID FROM COURSE
                    EXCEPT
                    SELECT Course_ID FROM ENROLLMENT);

-- ============================================================
-- Q4. Students enrolled in EVERY course of Data Science
-- π Student_ID,Name (STUDENT ⋈
--   (π Student_ID,Course_ID (ENROLLMENT) ÷
--    π Course_ID (σ Dept_ID=1 (COURSE))))
-- ============================================================
-- Intermediate 1: the divisor
SELECT Course_ID FROM COURSE WHERE Dept_ID = 1;
-- Intermediate 2: the dividend
SELECT Student_ID, Course_ID FROM ENROLLMENT;
-- Intermediate 3: (student, required course) pairs that are MISSING
SELECT s.Student_ID, c.Course_ID
FROM (SELECT DISTINCT Student_ID FROM ENROLLMENT) s
CROSS JOIN (SELECT Course_ID FROM COURSE WHERE Dept_ID = 1) c
WHERE NOT EXISTS (SELECT 1 FROM ENROLLMENT e
                  WHERE e.Student_ID = s.Student_ID
                    AND e.Course_ID  = c.Course_ID);
-- Final: MySQL has no division operator, so use double NOT EXISTS
SELECT s.Student_ID, s.Name
FROM STUDENT s
WHERE NOT EXISTS (
    SELECT 1 FROM COURSE c
    WHERE c.Dept_ID = 1
      AND NOT EXISTS (SELECT 1 FROM ENROLLMENT e
                      WHERE e.Student_ID = s.Student_ID
                        AND e.Course_ID  = c.Course_ID)
);

-- ============================================================
-- Q5. Students enrolled in Python (102) OR Statistics (103)
-- π Student_ID,Name (STUDENT ⋈
--   (π Student_ID (σ Course_ID=102 (ENROLLMENT)) ∪
--    π Student_ID (σ Course_ID=103 (ENROLLMENT))))
-- ============================================================
-- Intermediate 1 and 2
SELECT Student_ID FROM ENROLLMENT WHERE Course_ID = 102;
SELECT Student_ID FROM ENROLLMENT WHERE Course_ID = 103;
-- Final
SELECT Student_ID, Name FROM STUDENT
WHERE Student_ID IN (
    SELECT Student_ID FROM ENROLLMENT WHERE Course_ID = 102
    UNION
    SELECT Student_ID FROM ENROLLMENT WHERE Course_ID = 103
)
ORDER BY Student_ID;
