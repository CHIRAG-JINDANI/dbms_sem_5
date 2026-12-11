-- =====================================================
-- BANK MANAGEMENT SYSTEM  |  DBMS Project
-- File: 01_schema.sql
-- Purpose: Creates database `bank_db`, 7 normalized (3NF)
--          tables, integrity constraints, and indexes.
-- Compatible with: MySQL 8.0+ / MariaDB 10.5+
-- =====================================================

DROP DATABASE IF EXISTS bank_db;
CREATE DATABASE bank_db;
USE bank_db;

-- ---------------------------
-- 1. BRANCH
-- Stores bank branch master details.
-- 3NF: branch_name, city, ifsc_code depend only on branch_id.
-- ---------------------------
CREATE TABLE branch (
    branch_id    INT AUTO_INCREMENT PRIMARY KEY,
    branch_name  VARCHAR(60)  NOT NULL,
    city         VARCHAR(40)  NOT NULL,
    ifsc_code    VARCHAR(11)  NOT NULL UNIQUE,
    CONSTRAINT chk_branch_ifsc CHECK (CHAR_LENGTH(ifsc_code) = 11)
);

-- ---------------------------
-- 2. EMPLOYEE
-- Stores bank staff assigned to a branch (M:1 with branch).
-- ---------------------------
CREATE TABLE employee (
    emp_id     INT AUTO_INCREMENT PRIMARY KEY,
    emp_name   VARCHAR(60)    NOT NULL,
    role       ENUM('Manager','Teller','Loan Officer','Clerk') NOT NULL,
    salary     DECIMAL(10,2)  NOT NULL,
    branch_id  INT            NOT NULL,
    CONSTRAINT chk_emp_salary CHECK (salary > 0),
    CONSTRAINT fk_emp_branch  FOREIGN KEY (branch_id) REFERENCES branch(branch_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------
-- 3. CUSTOMER
-- Stores KYC and contact details for bank customers.
-- 3NF: all non-key attributes depend solely on customer_id.
-- ---------------------------
CREATE TABLE customer (
    customer_id  INT AUTO_INCREMENT PRIMARY KEY,
    first_name   VARCHAR(40)  NOT NULL,
    last_name    VARCHAR(40)  NOT NULL,
    dob          DATE         NOT NULL,
    phone        VARCHAR(15)  NOT NULL UNIQUE,
    email        VARCHAR(80)  NOT NULL UNIQUE,
    address      VARCHAR(120) NOT NULL,
    city         VARCHAR(40)  NOT NULL,
    pan_no       VARCHAR(10)  NOT NULL UNIQUE,
    created_at   TIMESTAMP    DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_cust_phone CHECK (CHAR_LENGTH(phone) >= 10),
    CONSTRAINT chk_cust_pan   CHECK (CHAR_LENGTH(pan_no) = 10)
);

-- ---------------------------
-- 4. ACCOUNT
-- Stores Savings/Current accounts owned by customers at a branch.
-- Auto-increment begins at 100001 for realistic account numbers.
-- ---------------------------
CREATE TABLE account (
    account_no    BIGINT AUTO_INCREMENT PRIMARY KEY,
    customer_id   INT           NOT NULL,
    branch_id     INT           NOT NULL,
    account_type  ENUM('Savings','Current') NOT NULL,
    balance       DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    status        ENUM('Active','Frozen','Closed') NOT NULL DEFAULT 'Active',
    opened_on     DATE          NOT NULL,
    CONSTRAINT chk_acc_balance  CHECK (balance >= 0),
    CONSTRAINT fk_acc_customer  FOREIGN KEY (customer_id) REFERENCES customer(customer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_acc_branch    FOREIGN KEY (branch_id)   REFERENCES branch(branch_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) AUTO_INCREMENT = 100001;

-- ---------------------------
-- 5. TRANSACTIONS
-- Immutable ledger of deposits, withdrawals, and transfers.
-- ---------------------------
CREATE TABLE transactions (
    txn_id       INT AUTO_INCREMENT PRIMARY KEY,
    account_no   BIGINT        NOT NULL,
    txn_type     ENUM('DEPOSIT','WITHDRAW','TRANSFER_IN','TRANSFER_OUT') NOT NULL,
    amount       DECIMAL(12,2) NOT NULL,
    txn_time     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    description  VARCHAR(100),
    CONSTRAINT chk_txn_amount  CHECK (amount > 0),
    CONSTRAINT fk_txn_account  FOREIGN KEY (account_no) REFERENCES account(account_no)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------
-- 6. LOAN
-- Tracks customer loan applications, terms, and approval status.
-- ---------------------------
CREATE TABLE loan (
    loan_id         INT AUTO_INCREMENT PRIMARY KEY,
    customer_id     INT           NOT NULL,
    branch_id       INT           NOT NULL,
    loan_type       ENUM('Home','Car','Education','Personal') NOT NULL,
    principal       DECIMAL(12,2) NOT NULL,
    interest_rate   DECIMAL(4,2)  NOT NULL,
    tenure_months   INT           NOT NULL,
    status          ENUM('Pending','Approved','Rejected','Closed') NOT NULL DEFAULT 'Pending',
    applied_on      DATE          NOT NULL,
    CONSTRAINT chk_loan_principal CHECK (principal > 0),
    CONSTRAINT chk_loan_rate      CHECK (interest_rate > 0),
    CONSTRAINT chk_loan_tenure    CHECK (tenure_months > 0),
    CONSTRAINT fk_loan_customer   FOREIGN KEY (customer_id) REFERENCES customer(customer_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loan_branch     FOREIGN KEY (branch_id)   REFERENCES branch(branch_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------
-- 7. LOAN PAYMENT
-- Records EMI / principal repayments made against an approved loan.
-- ---------------------------
CREATE TABLE loan_payment (
    payment_id  INT AUTO_INCREMENT PRIMARY KEY,
    loan_id     INT           NOT NULL,
    amount      DECIMAL(12,2) NOT NULL,
    paid_on     DATE          NOT NULL,
    CONSTRAINT chk_pay_amount CHECK (amount > 0),
    CONSTRAINT fk_pay_loan    FOREIGN KEY (loan_id) REFERENCES loan(loan_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------
-- INDEXES (optimize join and filter predicates)
-- ---------------------------
CREATE INDEX idx_emp_branch       ON employee(branch_id);
CREATE INDEX idx_account_customer ON account(customer_id);
CREATE INDEX idx_account_branch   ON account(branch_id);
CREATE INDEX idx_txn_account_time ON transactions(account_no, txn_time);
CREATE INDEX idx_loan_customer    ON loan(customer_id);
CREATE INDEX idx_loan_branch      ON loan(branch_id);
CREATE INDEX idx_loan_pay_loan    ON loan_payment(loan_id);
