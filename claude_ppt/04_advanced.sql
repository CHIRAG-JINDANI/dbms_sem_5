-- =====================================================
-- BANK MANAGEMENT SYSTEM  |  DBMS Project
-- File: 04_advanced.sql
-- Purpose: Triggers, Stored Procedures (ACID transfers),
--          Stored Function (EMI), Views, Audit Log, and RBAC Users.
-- Execution order: Run AFTER 01_schema.sql and 02_sample_data.sql
--                  so historical rows load without re-triggering balances.
-- =====================================================
USE bank_db;

-- Clean up existing routines/views/tables if re-running
DROP TRIGGER IF EXISTS trg_txn_before_insert;
DROP TRIGGER IF EXISTS trg_txn_after_insert;
DROP TRIGGER IF EXISTS trg_account_audit;
DROP TRIGGER IF EXISTS trg_loan_payment_before_insert;
DROP PROCEDURE IF EXISTS sp_deposit;
DROP PROCEDURE IF EXISTS sp_withdraw;
DROP PROCEDURE IF EXISTS sp_transfer;
DROP FUNCTION  IF EXISTS fn_loan_emi;
DROP VIEW IF EXISTS v_customer_accounts;
DROP VIEW IF EXISTS v_account_statement;
DROP VIEW IF EXISTS v_branch_summary;
DROP VIEW IF EXISTS v_active_loans;

-- Audit table: immutable record of every account balance change
CREATE TABLE IF NOT EXISTS audit_log (
    log_id       INT AUTO_INCREMENT PRIMARY KEY,
    account_no   BIGINT NOT NULL,
    old_balance  DECIMAL(14,2),
    new_balance  DECIMAL(14,2),
    changed_by   VARCHAR(80),
    changed_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_account FOREIGN KEY (account_no) REFERENCES account(account_no)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX idx_audit_account ON audit_log(account_no);

DELIMITER $$

-- TRIGGER 1: Validate account existence, status, and sufficient balance BEFORE insert
CREATE TRIGGER trg_txn_before_insert
BEFORE INSERT ON transactions
FOR EACH ROW
BEGIN
    DECLARE v_balance DECIMAL(14,2);
    DECLARE v_status  VARCHAR(10);

    SELECT balance, status INTO v_balance, v_status
    FROM account
    WHERE account_no = NEW.account_no;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account does not exist';
    END IF;
    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account is not active';
    END IF;
    IF NEW.txn_type IN ('WITHDRAW','TRANSFER_OUT') AND NEW.amount > v_balance THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient balance';
    END IF;
END$$

-- TRIGGER 2: Automatically synchronize account balance AFTER a valid transaction is inserted
CREATE TRIGGER trg_txn_after_insert
AFTER INSERT ON transactions
FOR EACH ROW
BEGIN
    UPDATE account
    SET balance = CASE
                      WHEN NEW.txn_type IN ('DEPOSIT','TRANSFER_IN') THEN balance + NEW.amount
                      ELSE balance - NEW.amount
                  END
    WHERE account_no = NEW.account_no;
END$$

-- TRIGGER 3: Record every balance modification into audit_log
CREATE TRIGGER trg_account_audit
AFTER UPDATE ON account
FOR EACH ROW
BEGIN
    IF OLD.balance <> NEW.balance THEN
        INSERT INTO audit_log (account_no, old_balance, new_balance, changed_by)
        VALUES (NEW.account_no, OLD.balance, NEW.balance, CURRENT_USER());
    END IF;
END$$

-- TRIGGER 4: Prevent loan repayments on non-approved (Pending/Rejected/Closed) loans
CREATE TRIGGER trg_loan_payment_before_insert
BEFORE INSERT ON loan_payment
FOR EACH ROW
BEGIN
    DECLARE v_loan_status VARCHAR(10);

    SELECT status INTO v_loan_status
    FROM loan
    WHERE loan_id = NEW.loan_id;

    IF v_loan_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan does not exist';
    END IF;
    IF v_loan_status <> 'Approved' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Repayments can only be recorded for Approved loans';
    END IF;
END$$

-- PROCEDURE 1: Atomic deposit
CREATE PROCEDURE sp_deposit(IN p_acc BIGINT, IN p_amt DECIMAL(12,2))
BEGIN
    INSERT INTO transactions (account_no, txn_type, amount, description)
    VALUES (p_acc, 'DEPOSIT', p_amt, 'Deposit');
END$$

-- PROCEDURE 2: Atomic withdrawal
CREATE PROCEDURE sp_withdraw(IN p_acc BIGINT, IN p_amt DECIMAL(12,2))
BEGIN
    INSERT INTO transactions (account_no, txn_type, amount, description)
    VALUES (p_acc, 'WITHDRAW', p_amt, 'Withdrawal');
END$$

-- PROCEDURE 3: Atomic fund transfer wrapped in an explicit ACID transaction.
-- Locks both accounts in deterministic order to avoid deadlocks; rolls back on any error.
CREATE PROCEDURE sp_transfer(IN p_from BIGINT, IN p_to BIGINT, IN p_amt DECIMAL(12,2))
BEGIN
    DECLARE v_dummy INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_amt IS NULL OR p_amt <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transfer amount must be greater than zero';
    END IF;

    IF p_from = p_to THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot transfer to the same account';
    END IF;

    START TRANSACTION;
        -- Deterministic row locking to prevent concurrent deadlocks
        SELECT COUNT(*) INTO v_dummy
        FROM account
        WHERE account_no IN (p_from, p_to)
        ORDER BY account_no
        FOR UPDATE;

        INSERT INTO transactions (account_no, txn_type, amount, description)
        VALUES (p_from, 'TRANSFER_OUT', p_amt, CONCAT('Transfer to ', p_to));

        INSERT INTO transactions (account_no, txn_type, amount, description)
        VALUES (p_to, 'TRANSFER_IN', p_amt, CONCAT('Transfer from ', p_from));
    COMMIT;
END$$

-- FUNCTION: Calculates standard reducing-balance monthly EMI
CREATE FUNCTION fn_loan_emi(p_principal DECIMAL(12,2), p_rate DECIMAL(4,2), p_months INT)
RETURNS DECIMAL(12,2)
DETERMINISTIC
BEGIN
    DECLARE r DECIMAL(12,8);
    IF p_months <= 0 OR p_principal <= 0 THEN
        RETURN 0.00;
    END IF;
    IF p_rate = 0 THEN
        RETURN ROUND(p_principal / p_months, 2);
    END IF;
    SET r = p_rate / 12 / 100;
    RETURN ROUND(p_principal * r * POW(1 + r, p_months) / (POW(1 + r, p_months) - 1), 2);
END$$

DELIMITER ;

-- ---------------------------
-- VIEWS (pre-joined read abstractions)
-- ---------------------------
CREATE VIEW v_customer_accounts AS
SELECT c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       a.account_no,
       a.account_type,
       a.balance,
       a.status,
       b.branch_name
FROM customer c
JOIN account a ON c.customer_id = a.customer_id
JOIN branch  b ON a.branch_id   = b.branch_id;

CREATE VIEW v_account_statement AS
SELECT t.account_no,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       t.txn_id,
       t.txn_type,
       t.amount,
       t.txn_time,
       t.description
FROM transactions t
JOIN account  a ON t.account_no  = a.account_no
JOIN customer c ON a.customer_id = c.customer_id;

CREATE VIEW v_branch_summary AS
SELECT b.branch_id,
       b.branch_name,
       COUNT(a.account_no)          AS total_accounts,
       COALESCE(SUM(a.balance), 0)  AS total_balance
FROM branch b
LEFT JOIN account a ON b.branch_id = a.branch_id AND a.status = 'Active'
GROUP BY b.branch_id, b.branch_name;

CREATE VIEW v_active_loans AS
SELECT l.loan_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       l.loan_type,
       l.principal,
       l.interest_rate,
       l.tenure_months,
       fn_loan_emi(l.principal, l.interest_rate, l.tenure_months) AS monthly_emi,
       COALESCE(SUM(p.amount), 0) AS total_paid
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
LEFT JOIN loan_payment p ON l.loan_id = p.loan_id
WHERE l.status = 'Approved'
GROUP BY l.loan_id, customer, l.loan_type, l.principal, l.interest_rate, l.tenure_months;

-- ---------------------------
-- ROLE-BASED ACCESS CONTROL (Database Users & Privileges)
-- ---------------------------
CREATE USER IF NOT EXISTS 'bank_admin'@'localhost'    IDENTIFIED BY 'Admin@123';
CREATE USER IF NOT EXISTS 'bank_teller'@'localhost'   IDENTIFIED BY 'Teller@123';
CREATE USER IF NOT EXISTS 'bank_customer'@'localhost' IDENTIFIED BY 'Cust@123';

GRANT ALL PRIVILEGES ON bank_db.* TO 'bank_admin'@'localhost';

-- Teller: read-only on tables/views + execute rights on money procedures & EMI function
GRANT SELECT ON bank_db.* TO 'bank_teller'@'localhost';
GRANT EXECUTE ON PROCEDURE bank_db.sp_deposit  TO 'bank_teller'@'localhost';
GRANT EXECUTE ON PROCEDURE bank_db.sp_withdraw TO 'bank_teller'@'localhost';
GRANT EXECUTE ON PROCEDURE bank_db.sp_transfer TO 'bank_teller'@'localhost';
GRANT EXECUTE ON FUNCTION  bank_db.fn_loan_emi TO 'bank_teller'@'localhost';

-- Customer: restricted strictly to customer-facing views
GRANT SELECT ON bank_db.v_customer_accounts TO 'bank_customer'@'localhost';
GRANT SELECT ON bank_db.v_account_statement TO 'bank_customer'@'localhost';
FLUSH PRIVILEGES;
