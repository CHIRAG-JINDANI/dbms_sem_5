# Bank Management System (DBMS Project) — Presentation Slides

**Course:** Database Management Systems (DBMS)  
**Team:** Chirag Jindani (`24AI020`) & Dhanalakshmi T. (`24AI101`)  
**Target Duration:** 4 Minutes (Slides: ~1.5 min | Live SQL & App Demo: ~2.5 min)

---

## Slide 1: Title Slide
- **Title:** Bank Management System (`bank_db`)
- **Subtitle:** A 3NF Relational Database & ACID-Compliant Banking Application
- **Course:** Database Management Systems (DBMS)
- **Team Members:**
  - Chirag Jindani — Roll No: `24AI020`
  - Dhanalakshmi T. — Roll No: `24AI101`

---

## Slide 2: Problem Statement & Objectives
- **Problem:** Manual or flat-file banking records suffer from data redundancy, update anomalies, partial fund transfers (loss of atomicity), and weak access controls.
- **Objectives:**
  1. Design a **Third Normal Form (3NF)** relational schema covering branches, staff, customers, accounts, transactions, loans, and repayments.
  2. Enforce data integrity at the database layer via `PRIMARY KEY`, `FOREIGN KEY`, `CHECK`, `UNIQUE`, and `NOT NULL` constraints.
  3. Guarantee **ACID atomicity** for fund transfers using stored procedures (`COMMIT` / `ROLLBACK`), row-level locking, and triggers.
  4. Provide **automated audit logging** and **Role-Based Access Control (RBAC)**.
  5. Deliver an interactive **Streamlit** web application connected live to MySQL.

---

## Slide 3: Database Design — ER Diagram & Normalization
- *(Embed/Show `BMS_Project/screenshots/er_diagram.png`)*
- **7 Core Entities + Audit Table:**
  - `branch (1) ── (N) employee`, `branch (1) ── (N) account`, `branch (1) ── (N) loan`
  - `customer (1) ── (N) account`, `customer (1) ── (N) loan`
  - `account (1) ── (N) transactions`, `account (1) ── (N) audit_log`
  - `loan (1) ── (N) loan_payment`
- **Normalization Summary:**
  - **1NF:** Atomic attributes, no repeating groups (separate `account` and `transactions` tables).
  - **2NF:** Single-column primary keys eliminate partial dependencies.
  - **3NF:** Non-key attributes depend *only* on the primary key (e.g., branch city & IFSC live in `branch`, not duplicated in `account` or `employee`).

---

## Slide 4: Advanced DBMS Features Implemented
- **4 Triggers:**
  - `trg_txn_before_insert`: Blocks inactive accounts & overdrafts (`SQLSTATE '45000'`).
  - `trg_txn_after_insert`: Auto-updates `account.balance`.
  - `trg_account_audit`: Logs every balance change to `audit_log`.
  - `trg_loan_payment_before_insert`: Blocks repayments on non-`Approved` loans.
- **3 Stored Procedures + 1 Function:**
  - `sp_deposit`, `sp_withdraw`, `sp_transfer` (explicit `START TRANSACTION` + `FOR UPDATE` + `ROLLBACK` handler).
  - `fn_loan_emi(principal, rate, months)`: Deterministic monthly EMI calculation.
- **4 Views & 3 RBAC Users:**
  - `v_customer_accounts`, `v_account_statement`, `v_branch_summary`, `v_active_loans`.
  - `bank_admin` (full), `bank_teller` (read + money procedures), `bank_customer` (2 views only).

---

## Slide 5: Live Demo Architecture & Flow
- **Backend:** MySQL (`bank_db`, 96 initial sample records)
- **Frontend:** Python + Streamlit (`app/app.py` on `http://localhost:8501`)
- **Live Demo Checklist:**
  1. Show `SHOW FULL TABLES;` & sample query in MySQL CLI
  2. Dashboard KPIs & Branch Chart
  3. Customer Search & Add/Update
  4. Atomic Transfer (`₹5,000`: `100001 → 100002`) + Overdraft Rejection (`₹99,999,999`)
  5. Account Statement & `audit_log` in Reports
  6. Active Loans + `fn_loan_emi` Calculator

---

## Slide 6: Conclusion & Future Scope
- **Outcomes:** Zero-redundancy 3NF schema, enforced ACID transfers, immutable audit trail, and role-based security.
- **Limitations & Future Scope:** Add password hashing for app-level customer logins, scheduled batch interest calculation, and multi-currency / UPI ledger extensions.
