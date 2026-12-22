-- ============================================================
-- Name            : Shejal Das
-- Roll Number     : RU-25-11349
-- Course          : B.Tech CSE (Data Science)
-- Unit Number     : 4
-- Question Number : 4.3
-- Practical Title : Transaction Schedule & Concurrency Control Simulator
-- Database        : MySQL 8.0 (MySQL Workbench 8.0)
-- ============================================================

-- ------------------------------------------------------------
-- LOST UPDATE SCHEDULE (account A = 1000)
-- Step  T1 (withdraw 100)     T2 (deposit 200)
--  1    R(A) = 1000
--  2                          R(A) = 1000
--  3    W(A) = 900
--  4                          W(A) = 1200   <- T1's update is lost
--  5    COMMIT
--  6                          COMMIT
-- Correct balance = 1100, but the result is 1200.
-- ------------------------------------------------------------

DROP DATABASE IF EXISTS bank_db;
CREATE DATABASE bank_db;
USE bank_db;

CREATE TABLE Account (
    account_id INT PRIMARY KEY,
    holder     VARCHAR(50) NOT NULL,
    balance    DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_balance CHECK (balance >= 0)
);
INSERT INTO Account VALUES (1,'Anita',1000), (2,'Vivek',500);

-- 1. Simulation of the bad schedule in one session
--    (@t1 and @t2 are each transaction's private copy)
SELECT balance INTO @t1 FROM Account WHERE account_id = 1;  -- step 1
SELECT balance INTO @t2 FROM Account WHERE account_id = 1;  -- step 2
UPDATE Account SET balance = @t1 - 100 WHERE account_id = 1; -- step 3
UPDATE Account SET balance = @t2 + 200 WHERE account_id = 1; -- step 4
SELECT balance AS wrong_balance FROM Account WHERE account_id = 1;

-- 2. Precedence graph: store the schedule and find conflicts
CREATE TABLE Schedule_Op (
    step INT PRIMARY KEY,
    txn  CHAR(2) NOT NULL,
    op   CHAR(1) NOT NULL CHECK (op IN ('R','W')),
    item CHAR(1) NOT NULL
);
INSERT INTO Schedule_Op VALUES
(1,'T1','R','A'), (2,'T2','R','A'), (3,'T1','W','A'), (4,'T2','W','A');

-- Edge Ti -> Tj: same item, different transactions, at least one
-- write, and Ti's operation comes first
CREATE VIEW Precedence_Edge AS
SELECT DISTINCT a.txn AS from_txn, b.txn AS to_txn
FROM Schedule_Op a
JOIN Schedule_Op b
  ON a.item = b.item AND a.txn <> b.txn AND a.step < b.step
 AND (a.op = 'W' OR b.op = 'W');

SELECT * FROM Precedence_Edge;

-- With two transactions, edges in both directions mean a cycle
SELECT IF(COUNT(*) > 0, 'Cycle: NOT conflict serializable',
                        'No cycle: conflict serializable') AS result
FROM Precedence_Edge x
JOIN Precedence_Edge y ON x.from_txn = y.to_txn AND x.to_txn = y.from_txn;

-- 3. Corrected schedule: T1 finishes fully before T2 (serial)
UPDATE Account SET balance = 1000 WHERE account_id = 1;

START TRANSACTION;                                   -- T1
SELECT balance FROM Account WHERE account_id = 1 FOR UPDATE;
UPDATE Account SET balance = balance - 100 WHERE account_id = 1;
COMMIT;

START TRANSACTION;                                   -- T2
SELECT balance FROM Account WHERE account_id = 1 FOR UPDATE;
UPDATE Account SET balance = balance + 200 WHERE account_id = 1;
COMMIT;

SELECT balance AS correct_balance FROM Account WHERE account_id = 1;

TRUNCATE TABLE Schedule_Op;
INSERT INTO Schedule_Op VALUES
(1,'T1','R','A'), (2,'T1','W','A'), (3,'T2','R','A'), (4,'T2','W','A');
SELECT * FROM Precedence_Edge;   -- only T1 -> T2
SELECT IF(COUNT(*) > 0, 'Cycle: NOT conflict serializable',
                        'No cycle: conflict serializable') AS result
FROM Precedence_Edge x
JOIN Precedence_Edge y ON x.from_txn = y.to_txn AND x.to_txn = y.from_txn;

-- 4. SQL transaction with COMMIT and ROLLBACK
DELIMITER $$
CREATE PROCEDURE transfer_money(IN p_from INT, IN p_to INT, IN p_amt DECIMAL(10,2))
BEGIN
    DECLARE v_balance DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    -- lock both rows in the same order to reduce deadlocks
    SELECT COUNT(*) INTO @locked FROM Account
    WHERE account_id IN (p_from, p_to) FOR UPDATE;
    SELECT balance INTO v_balance FROM Account WHERE account_id = p_from;

    IF @locked = 2 AND p_amt > 0 AND v_balance >= p_amt THEN
        UPDATE Account SET balance = balance - p_amt WHERE account_id = p_from;
        UPDATE Account SET balance = balance + p_amt WHERE account_id = p_to;
        COMMIT;
        SELECT 'Transfer committed' AS status;
    ELSE
        ROLLBACK;
        SELECT 'Transfer rolled back' AS status;
    END IF;
END$$
DELIMITER ;

CALL transfer_money(1,2,300);    -- succeeds
SELECT * FROM Account;
CALL transfer_money(2,1,5000);   -- insufficient balance
SELECT * FROM Account;           -- unchanged

-- ------------------------------------------------------------
-- 5. THEORY
-- ACID
--   Atomicity   : all steps happen or none do.
--   Consistency : rules such as balance >= 0 stay true.
--   Isolation   : transactions do not disturb each other.
--   Durability  : committed data survives failure.
-- Recoverable schedule  : if T2 reads T1's data, T2 commits only
--                         after T1 commits.
-- Cascadeless schedule  : transactions read only committed data,
--                         so one abort does not force others to abort.
--   The corrected serial schedule is both.
-- Locking : FOR UPDATE takes an exclusive row lock, so T2 waits
--           until T1 commits. Under strict two-phase locking the
--           locks are held until COMMIT or ROLLBACK.
-- Timestamp ordering : each transaction gets a timestamp. With
--           TS(T1) < TS(T2), after T2 has read A, T1's write of A
--           is too late, so T1 is rolled back and restarted.
--           This is theory only: InnoDB uses locks and MVCC,
--           not basic timestamp ordering.
--
-- 6. REAL TWO-SESSION TEST (open two Workbench query tabs
--    connected separately, and run line by line)
--   Tab 1: USE bank_db; START TRANSACTION;
--   Tab 1: SELECT balance FROM Account WHERE account_id=1 FOR UPDATE;
--   Tab 2: USE bank_db; START TRANSACTION;
--   Tab 2: SELECT balance FROM Account WHERE account_id=1 FOR UPDATE;
--          (Tab 2 waits)
--   Tab 1: UPDATE Account SET balance=balance-100 WHERE account_id=1;
--   Tab 1: COMMIT;          (Tab 2 now continues with the new value)
--   Tab 2: UPDATE Account SET balance=balance+200 WHERE account_id=1;
--   Tab 2: COMMIT;
-- ------------------------------------------------------------
