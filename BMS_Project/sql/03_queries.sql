-- =====================================================
-- BANK MANAGEMENT SYSTEM  |  DBMS Project
-- File: 03_queries.sql
-- Purpose: Demonstrates all required SQL query categories:
--   1. Basic SELECT and WHERE
--   2. Multi-table JOINs
--   3. Aggregate Functions (COUNT, SUM, AVG, GROUP BY, HAVING)
--   4. Nested Queries / Subqueries
--   5. UPDATE and DELETE Operations
-- =====================================================
USE bank_db;

-- =====================================================
-- CATEGORY 1: BASIC SELECT AND WHERE
-- =====================================================

-- Q1: Active high-value accounts with balance above 1,00,000
SELECT account_no, customer_id, account_type, balance, branch_id
FROM account
WHERE balance > 100000 AND status = 'Active'
ORDER BY balance DESC;

-- Q2: Last 5 transactions for account 100001
SELECT txn_id, txn_type, amount, txn_time, description
FROM transactions
WHERE account_no = 100001
ORDER BY txn_time DESC
LIMIT 5;

-- =====================================================
-- CATEGORY 2: MULTI-TABLE JOINS
-- =====================================================

-- Q3: All customers with their accounts and home branch (3-table INNER JOIN)
SELECT c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       a.account_no,
       a.account_type,
       a.balance,
       a.status,
       b.branch_name
FROM customer c
JOIN account a ON c.customer_id = a.customer_id
JOIN branch  b ON a.branch_id   = b.branch_id
ORDER BY c.customer_id, a.account_no;

-- Q4: Approved loans with customer name, branch name, and total paid so far (LEFT JOIN)
SELECT l.loan_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       b.branch_name,
       l.loan_type,
       l.principal,
       COALESCE(SUM(lp.amount), 0) AS total_repaid
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
JOIN branch   b ON l.branch_id   = b.branch_id
LEFT JOIN loan_payment lp ON l.loan_id = lp.loan_id
WHERE l.status = 'Approved'
GROUP BY l.loan_id, customer, b.branch_name, l.loan_type, l.principal
ORDER BY l.loan_id;

-- =====================================================
-- CATEGORY 3: AGGREGATE FUNCTIONS (COUNT, SUM, AVG, GROUP BY, HAVING)
-- =====================================================

-- Q5: Total active accounts and balance per branch
SELECT b.branch_name,
       COUNT(a.account_no) AS total_accounts,
       SUM(a.balance)      AS total_balance
FROM branch b
JOIN account a ON b.branch_id = a.branch_id
WHERE a.status = 'Active'
GROUP BY b.branch_name
ORDER BY total_balance DESC;

-- Q6: Customers holding more than one bank account (GROUP BY + HAVING)
SELECT c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       COUNT(*) AS num_accounts,
       SUM(a.balance) AS combined_balance
FROM customer c
JOIN account a ON c.customer_id = a.customer_id
GROUP BY c.customer_id, customer
HAVING COUNT(*) > 1;

-- Q7: Average, minimum, and maximum balance by account type
SELECT account_type,
       COUNT(*)                  AS total_accounts,
       ROUND(AVG(balance), 2)    AS avg_balance,
       MIN(balance)              AS min_balance,
       MAX(balance)              AS max_balance
FROM account
GROUP BY account_type;

-- Q8: Transaction volume and value breakdown by transaction type
SELECT txn_type,
       COUNT(*)    AS txn_count,
       SUM(amount) AS total_amount
FROM transactions
GROUP BY txn_type
ORDER BY total_amount DESC;

-- =====================================================
-- CATEGORY 4: NESTED QUERIES / SUBQUERIES
-- =====================================================

-- Q9: Customers who have never applied for any loan (non-correlated subquery)
SELECT customer_id,
       CONCAT(first_name, ' ', last_name) AS customer,
       city
FROM customer
WHERE customer_id NOT IN (SELECT customer_id FROM loan)
ORDER BY customer_id;

-- Q10: Accounts whose balance exceeds the overall average account balance (scalar subquery)
SELECT a.account_no,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       a.account_type,
       a.balance
FROM account a
JOIN customer c ON a.customer_id = c.customer_id
WHERE a.balance > (SELECT AVG(balance) FROM account)
ORDER BY a.balance DESC;

-- =====================================================
-- CATEGORY 5: UPDATE AND DELETE OPERATIONS
-- (Note: Modifies sample data; re-run 01, 02, 04 to reset.)
-- =====================================================

-- Q11: UPDATE a customer's phone and address (with before/after verification)
SELECT customer_id, phone, address FROM customer WHERE customer_id = 1;
UPDATE customer
SET phone = '9811111111', address = '15 Shivaji Nagar'
WHERE customer_id = 1;
SELECT customer_id, phone, address FROM customer WHERE customer_id = 1;

-- Q12: UPDATE a pending loan application to Approved
SELECT loan_id, customer_id, loan_type, status FROM loan WHERE loan_id = 6;
UPDATE loan
SET status = 'Approved'
WHERE loan_id = 6 AND status = 'Pending';
SELECT loan_id, customer_id, loan_type, status FROM loan WHERE loan_id = 6;

-- Q13: DELETE a rejected loan application (safe: has zero child loan_payment rows)
SELECT loan_id, customer_id, loan_type, status FROM loan WHERE loan_id = 7;
DELETE FROM loan
WHERE loan_id = 7 AND status = 'Rejected';
SELECT loan_id, customer_id, loan_type, status FROM loan ORDER BY loan_id;

-- =====================================================
-- CONSTRAINT VERIFICATION TESTS (uncomment one at a time; expected to fail)
-- =====================================================
-- INSERT INTO transactions (account_no, txn_type, amount) VALUES (100001, 'DEPOSIT', -500);
-- INSERT INTO account (customer_id, branch_id, account_type, balance, opened_on) VALUES (99, 1, 'Savings', 0, '2025-01-01');
-- INSERT INTO customer (first_name, last_name, dob, phone, email, address, city, pan_no) VALUES ('A','B','2000-01-01','9800000001','x@y.com','a','b','ZZZZZ0000Z');
