-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 2
-- Question Number : 2.2
-- Practical Title : Relational Model, Keys & Integrity Constraints
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- KEY ANALYSIS
-- Table            | Candidate keys                  | Primary key
-- Student          | student_id, roll_no, email      | student_id
-- Subject          | subject_id, subject_code        | subject_id
-- Exam             | exam_id, (subject_id,exam_date) | exam_id
-- Question         | question_id, (exam_id,q_number) | question_id
-- Student_Response | response_id,
--                  | (student_id,question_id)        | (student_id,question_id)
--                  (response_id is not used here, so it is not created)
-- A super key is any set containing a candidate key,
-- e.g. (student_id, name). A candidate key is a minimal super key.
--
-- CONSTRAINT TYPES
-- Domain      : data type, ENUM, CHECK, NOT NULL
-- Entity      : PRIMARY KEY is unique and never NULL
-- Referential : FOREIGN KEY must match an existing parent row
-- ------------------------------------------------------------

DROP DATABASE IF EXISTS online_exam_db;
CREATE DATABASE online_exam_db;
USE online_exam_db;

CREATE TABLE Student (
    student_id INT PRIMARY KEY,
    roll_no    VARCHAR(20) NOT NULL UNIQUE,
    name       VARCHAR(50) NOT NULL,
    email      VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE Subject (
    subject_id   INT PRIMARY KEY,
    subject_code VARCHAR(10) NOT NULL UNIQUE,
    subject_name VARCHAR(50) NOT NULL
);

CREATE TABLE Exam (
    exam_id    INT PRIMARY KEY,
    subject_id INT  NOT NULL,
    exam_date  DATE NOT NULL,
    max_marks  INT  NOT NULL,
    UNIQUE (subject_id, exam_date),
    CONSTRAINT chk_max_marks CHECK (max_marks BETWEEN 1 AND 100),
    FOREIGN KEY (subject_id) REFERENCES Subject(subject_id)
);

CREATE TABLE Question (
    question_id    INT PRIMARY KEY,
    exam_id        INT          NOT NULL,
    q_number       INT          NOT NULL,
    question_text  VARCHAR(200) NOT NULL,
    correct_option CHAR(1)      NOT NULL,
    marks          INT          NOT NULL,
    UNIQUE (exam_id, q_number),
    CONSTRAINT chk_correct CHECK (correct_option IN ('A','B','C','D')),
    CONSTRAINT chk_marks   CHECK (marks > 0),
    FOREIGN KEY (exam_id) REFERENCES Exam(exam_id)
);

CREATE TABLE Student_Response (
    student_id      INT     NOT NULL,
    question_id     INT     NOT NULL,
    selected_option CHAR(1) NOT NULL,
    PRIMARY KEY (student_id, question_id),
    CONSTRAINT chk_selected CHECK (selected_option IN ('A','B','C','D')),
    FOREIGN KEY (student_id)  REFERENCES Student(student_id),
    FOREIGN KEY (question_id) REFERENCES Question(question_id)
);

INSERT INTO Student VALUES
(1,'R001','Ananya Roy','ananya@example.com'),
(2,'R002','Harsh Patel','harsh@example.com'),
(3,'R003','Sneha Nair','sneha@example.com');

INSERT INTO Subject VALUES (1,'CS201','DBMS'), (2,'CS202','Java');

INSERT INTO Exam VALUES (1,1,'2026-12-10',10), (2,2,'2026-12-12',5);

INSERT INTO Question VALUES
(1,1,1,'Which key uniquely identifies a row? A) Primary B) Foreign C) None D) All','A',5),
(2,1,2,'Which command removes a table? A) DELETE B) DROP C) UPDATE D) SELECT','B',5),
(3,2,1,'Which keyword creates an object? A) class B) int C) new D) this','C',5);

INSERT INTO Student_Response VALUES
(1,1,'A'), (1,2,'B'), (2,1,'C'), (2,2,'B'), (3,3,'C');

SELECT * FROM Student;
SELECT * FROM Subject;
SELECT * FROM Exam;
SELECT * FROM Question;
SELECT * FROM Student_Response;

-- Verification: score of each student in each exam
SELECT s.name, sub.subject_name,
       SUM(IF(r.selected_option = q.correct_option, q.marks, 0)) AS score
FROM Student_Response r
JOIN Student s   ON r.student_id  = s.student_id
JOIN Question q  ON r.question_id = q.question_id
JOIN Exam e      ON q.exam_id     = e.exam_id
JOIN Subject sub ON e.subject_id  = sub.subject_id
GROUP BY s.student_id, s.name, sub.subject_name
ORDER BY s.name;

-- ------------------------------------------------------------
-- INVALID CASES
-- A procedure tries each statement, catches the error and shows
-- MySQL's real message, so the whole script keeps running.
-- ------------------------------------------------------------
DELIMITER $$
CREATE PROCEDURE test_invalid(IN p_case VARCHAR(80), IN p_sql TEXT)
BEGIN
    DECLARE v_msg TEXT DEFAULT 'WARNING: statement was accepted';
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;

    SET @stmt_text = p_sql;
    PREPARE stmt FROM @stmt_text;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;

    SELECT p_case AS test_case, v_msg AS result;
END$$
DELIMITER ;

-- Case 1 (Entity integrity): duplicate primary key is rejected
CALL test_invalid('Duplicate student_id',
  'INSERT INTO Student VALUES (1,''R009'',''Test'',''test@example.com'')');

-- Case 2 (Referential integrity): student 99 does not exist
CALL test_invalid('Unknown student in response',
  'INSERT INTO Student_Response VALUES (99,1,''A'')');

-- Case 3 (Domain integrity): only A, B, C or D is allowed
CALL test_invalid('Invalid option E on update',
  'UPDATE Student_Response SET selected_option = ''E'' WHERE student_id = 1 AND question_id = 1');

-- Case 4 (Referential integrity): a parent row with children cannot be deleted
CALL test_invalid('Delete student who has responses',
  'DELETE FROM Student WHERE student_id = 1');

-- Data is unchanged after all rejected statements
SELECT COUNT(*) AS students FROM Student;
SELECT * FROM Student_Response WHERE student_id = 1;
