-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 1
-- Question Number : 1.2
-- Practical Title : Relational Database Design for a Clinic
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- A. ENTITIES AND RELATIONSHIPS
--    Patient 1---M Appointment M---1 Doctor
--    Appointment 1---M Prescription
--    Appointment 1---1 Bill
-- ------------------------------------------------------------

-- 1. Database creation
DROP DATABASE IF EXISTS clinic_db;
CREATE DATABASE clinic_db;
USE clinic_db;

-- 2. Schema (structure). Column comments feed the data dictionary.
CREATE TABLE Patient (
    patient_id   INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Unique patient number',
    full_name    VARCHAR(60)  NOT NULL          COMMENT 'Patient name',
    date_of_birth DATE        NOT NULL          COMMENT 'Used to calculate age',
    gender       ENUM('Female','Male','Other') NOT NULL COMMENT 'Gender',
    phone        VARCHAR(15)  NOT NULL UNIQUE   COMMENT 'Contact number',
    city         VARCHAR(40)                    COMMENT 'City of residence'
);

CREATE TABLE Doctor (
    doctor_id        INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Unique doctor number',
    full_name        VARCHAR(60) NOT NULL        COMMENT 'Doctor name',
    specialization   VARCHAR(40) NOT NULL        COMMENT 'Medical speciality',
    phone            VARCHAR(15) NOT NULL UNIQUE COMMENT 'Contact number',
    consultation_fee DECIMAL(8,2) NOT NULL       COMMENT 'Fee per visit in rupees',
    CONSTRAINT chk_fee CHECK (consultation_fee > 0)
);

CREATE TABLE Appointment (
    appointment_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Unique appointment number',
    patient_id     INT  NOT NULL COMMENT 'Patient who booked',
    doctor_id      INT  NOT NULL COMMENT 'Doctor consulted',
    appt_date      DATE NOT NULL COMMENT 'Appointment date',
    appt_time      TIME NOT NULL COMMENT 'Appointment time',
    status         ENUM('Scheduled','Completed','Cancelled') NOT NULL DEFAULT 'Scheduled' COMMENT 'Current status',
    -- A doctor cannot be double-booked (helps with concurrent access)
    CONSTRAINT uq_doctor_slot UNIQUE (doctor_id, appt_date, appt_time),
    CONSTRAINT fk_appt_patient FOREIGN KEY (patient_id) REFERENCES Patient(patient_id),
    CONSTRAINT fk_appt_doctor  FOREIGN KEY (doctor_id)  REFERENCES Doctor(doctor_id)
);

CREATE TABLE Prescription (
    prescription_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Unique prescription line',
    appointment_id  INT         NOT NULL COMMENT 'Visit at which it was written',
    medicine_name   VARCHAR(60) NOT NULL COMMENT 'Medicine prescribed',
    dosage          VARCHAR(30) NOT NULL COMMENT 'Dose and frequency',
    duration_days   INT         NOT NULL COMMENT 'Number of days',
    CONSTRAINT chk_days CHECK (duration_days > 0),
    CONSTRAINT fk_presc_appt FOREIGN KEY (appointment_id) REFERENCES Appointment(appointment_id)
);

CREATE TABLE Bill (
    bill_id        INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Unique bill number',
    appointment_id INT          NOT NULL UNIQUE COMMENT 'One bill per appointment',
    amount         DECIMAL(10,2) NOT NULL       COMMENT 'Total amount in rupees',
    bill_date      DATE         NOT NULL        COMMENT 'Date of billing',
    payment_status ENUM('Pending','Paid') NOT NULL DEFAULT 'Pending' COMMENT 'Payment state',
    CONSTRAINT chk_amount CHECK (amount >= 0),
    CONSTRAINT fk_bill_appt FOREIGN KEY (appointment_id) REFERENCES Appointment(appointment_id)
);

-- 3. Sample data (this is the database INSTANCE at this moment)
INSERT INTO Patient (full_name, date_of_birth, gender, phone, city) VALUES
('Aarav Sharma','1998-04-12','Male','9000000001','Raipur'),
('Priya Verma','2001-09-23','Female','9000000002','Bhilai'),
('Rohan Sahu','1985-01-05','Male','9000000003','Durg'),
('Neha Gupta','1992-11-30','Female','9000000004','Raipur');

INSERT INTO Doctor (full_name, specialization, phone, consultation_fee) VALUES
('Dr. Meera Iyer','General Medicine','9100000001',400),
('Dr. Vikram Rao','Dermatology','9100000002',600),
('Dr. Anjali Das','Paediatrics','9100000003',500);

INSERT INTO Appointment (patient_id, doctor_id, appt_date, appt_time, status) VALUES
(1,1,'2026-12-01','10:00','Completed'),
(2,2,'2026-12-01','11:00','Completed'),
(3,1,'2026-12-02','10:30','Completed'),
(4,3,'2026-12-03','12:00','Scheduled'),
(1,2,'2026-12-05','16:00','Scheduled');

INSERT INTO Prescription (appointment_id, medicine_name, dosage, duration_days) VALUES
(1,'Paracetamol 500mg','1 tablet twice a day',3),
(1,'Cetirizine 10mg','1 tablet at night',5),
(2,'Clotrimazole cream','Apply twice a day',14),
(3,'ORS sachet','1 sachet thrice a day',2);

INSERT INTO Bill (appointment_id, amount, bill_date, payment_status) VALUES
(1,450,'2026-12-01','Paid'),
(2,780,'2026-12-01','Paid'),
(3,430,'2026-12-02','Pending');

-- 4. Data dictionary (read from MySQL metadata)
SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_KEY, COLUMN_COMMENT
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'clinic_db'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- 5. Schema vs instance
-- SCHEMA   = structure of the database; changes rarely.
DESCRIBE Patient;
SHOW CREATE TABLE Appointment;
-- INSTANCE = data stored at a given moment; changes often.
SELECT * FROM Patient;
SELECT * FROM Doctor;
SELECT * FROM Appointment;
SELECT * FROM Prescription;
SELECT * FROM Bill;

-- 6. Verification query joining all entities
SELECT a.appointment_id, p.full_name AS patient, d.full_name AS doctor,
       a.appt_date, a.status, b.amount, b.payment_status
FROM Appointment a
JOIN Patient p ON a.patient_id = p.patient_id
JOIN Doctor  d ON a.doctor_id  = d.doctor_id
LEFT JOIN Bill b ON a.appointment_id = b.appointment_id
ORDER BY a.appointment_id;

-- ------------------------------------------------------------
-- 7. WHY A DBMS IS BETTER THAN INDEPENDENT FILES
-- Redundancy  : Patient details are stored once; other tables use patient_id.
-- Consistency : A phone number is updated in one row, and constraints
--               (PK, FK, UNIQUE, CHECK) block invalid data.
-- Concurrency : Transactions, row locks and the unique doctor slot stop two
--               receptionists booking the same doctor at the same time.
-- Recovery    : InnoDB logs let committed data survive a crash, and
--               uncommitted changes can be rolled back. Backups add safety.
-- With separate files the programmer must handle all of this manually.
-- ------------------------------------------------------------

-- Demonstration of consistency: one update is reflected everywhere
UPDATE Patient SET phone = '9000000099' WHERE patient_id = 1;
SELECT a.appointment_id, p.full_name, p.phone
FROM Appointment a JOIN Patient p USING (patient_id)
WHERE p.patient_id = 1;

-- Demonstration of recovery: an unfinished change is rolled back
START TRANSACTION;
UPDATE Bill SET amount = 0 WHERE bill_id = 1;
SELECT * FROM Bill WHERE bill_id = 1;   -- shows 0.00 inside transaction
ROLLBACK;
SELECT * FROM Bill WHERE bill_id = 1;   -- original 450.00 is back
