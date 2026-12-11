# Bank Management System (DBMS Course Project)

**Course:** Database Management Systems (DBMS)  
**Team Members:**
- Chirag Jindani (`24AI020`)
- Dhanalakshmi T. (`24AI101`)

---

## 1. About the Project

The **Bank Management System** is a database application built with **MySQL** and **Python (Streamlit)**. It manages branches, employees, customers, bank accounts, transactions, loans, loan repayments, and an automated audit log on a **Third Normal Form (3NF)** schema.

### Key Features
- **3NF Schema (`bank_db`):** 7 core tables (`branch`, `employee`, `customer`, `account`, `transactions`, `loan`, `loan_payment`) plus `audit_log`, enforced with primary keys, foreign keys (`ON DELETE RESTRICT ON UPDATE CASCADE`), `CHECK`, `UNIQUE`, and `NOT NULL` constraints, and indexes.
- **Stored Procedures (ACID Transactions):** `sp_deposit`, `sp_withdraw`, and `sp_transfer`. `sp_transfer` runs inside a `START TRANSACTION ... COMMIT` block with row locking (`FOR UPDATE`) and `ROLLBACK` on errors so partial transfers cannot happen.
- **Triggers & Function:**
  - `trg_txn_before_insert`: Blocks transactions on inactive/missing accounts and prevents overdrafts.
  - `trg_txn_after_insert`: Automatically updates `account.balance` after a valid transaction.
  - `trg_account_audit`: Records every balance change (`old_balance`, `new_balance`, `changed_by`, `changed_at`) in `audit_log`.
  - `trg_loan_payment_before_insert`: Allows repayments only for `Approved` loans.
  - `fn_loan_emi`: Calculates monthly loan EMI.
- **Views & User Privileges:** 4 views (`v_customer_accounts`, `v_account_statement`, `v_branch_summary`, `v_active_loans`) and 3 MySQL users (`bank_admin`, `bank_teller`, `bank_customer`).
- **Streamlit Front End:** Web interface for the dashboard, customer management, opening/updating accounts, deposits/withdrawals/transfers, account statements, loan management, EMI calculator, and SQL reports.

---

## 2. Folder Structure

```text
BMS_Project/
├── README.md                              # Project overview and setup instructions
├── sql/
│   ├── 01_schema.sql                      # Creates bank_db, 7 tables, constraints, and indexes
│   ├── 02_sample_data.sql                 # Inserts 96 sample records across the 7 base tables
│   ├── 03_queries.sql                     # 13 SQL queries (SELECT/WHERE, JOIN, Aggregates, Subqueries, UPDATE/DELETE)
│   └── 04_advanced.sql                    # Triggers, procedures, EMI function, views, audit_log, and users
├── app/
│   ├── app.py                             # Streamlit web application
│   └── requirements.txt                   # Python dependencies
├── screenshots/
│   ├── er_diagram.png                     # Entity-Relationship diagram
│   ├── db_schema_tables.png               # Tables, views, and row counts
│   ├── db_sample_records.png              # Sample data output
│   ├── queries_basic_joins.png            # Basic SELECT/WHERE and JOIN query outputs
│   ├── queries_aggregates_subqueries.png  # Aggregate and subquery outputs
│   ├── queries_update_delete_acid.png     # UPDATE, DELETE, sp_transfer, and audit_log outputs
│   └── app_*.png                          # Streamlit application screenshots
├── report/
│   ├── BMS_Project_Report.pdf             # 9-page DBMS project report
│   └── BMS_Project_Report.tex             # LaTeX source for the report
└── video/
    └── PUT_VIDEO_HERE.txt                 # Reminder for placing BMS_Project_Demo.mp4
```

---

## 3. Software Requirements

| Software | Version |
|---|---|
| MySQL Server | 8.0 or newer (tested on MySQL 26.10.0; MariaDB 10.5+ also works) |
| Python | 3.9 or newer (tested on Python 3.11) |
| Python packages | `streamlit>=1.50`, `mysql-connector-python>=8.0`, `pandas>=2.0` (see `app/requirements.txt`) |
| OS | macOS, Windows, or Linux |

---

## 4. Database Configuration & Setup

1. **Start MySQL Server** on `localhost:3306` (on macOS with Homebrew: `brew services start mysql`).
2. **Run the SQL setup scripts in order** from `BMS_Project/`:
   ```bash
   mysql -u root -p < sql/01_schema.sql
   mysql -u root -p < sql/02_sample_data.sql
   mysql -u root -p < sql/04_advanced.sql
   ```
   *(Omit `-p` if your local `root` user has no password.)*

3. **Run the demonstration queries (`03_queries.sql`):**
   ```bash
   mysql -u root -p --table < sql/03_queries.sql
   ```
   > **Note:** `03_queries.sql` ends with `UPDATE` and `DELETE` examples (Q11–Q13) that modify sample rows. Re-run `01_schema.sql`, `02_sample_data.sql`, and `04_advanced.sql` to restore the original 96 records.

4. **Check the database objects:**
   ```bash
   mysql -u root -p -e "USE bank_db; SHOW FULL TABLES;"
   ```
   This lists the 8 base tables (`account`, `audit_log`, `branch`, `customer`, `employee`, `loan`, `loan_payment`, `transactions`) and 4 views (`v_account_statement`, `v_active_loans`, `v_branch_summary`, `v_customer_accounts`).

### Database Users Created by `04_advanced.sql`
| User | Password | Privileges |
|---|---|---|
| `bank_admin` | `Admin@123` | Full privileges on `bank_db.*` |
| `bank_teller` | `Teller@123` | `SELECT` on `bank_db.*` and `EXECUTE` on `sp_deposit`, `sp_withdraw`, `sp_transfer`, `fn_loan_emi` |
| `bank_customer` | `Cust@123` | `SELECT` only on `v_customer_accounts` and `v_account_statement` |

---

## 5. Running the Application

```bash
cd BMS_Project/app
pip install -r requirements.txt
streamlit run app.py
```

Open **http://localhost:8501** in your browser. In the left sidebar, enter your DB host (`localhost`), DB user (`root` or `bank_admin`), and DB password (or set `BANK_DB_HOST`, `BANK_DB_USER`, `BANK_DB_PASSWORD` as environment variables).

### Demo Steps
1. **Dashboard:** Check customer/account/loan counts, branch balances, and recent transactions.
2. **Customers & Accounts:** Search customers, add or update a customer, and open or freeze an account.
3. **Transactions:**
   - Transfer `₹5,000` from `100001` to `100002` and verify both balances update together.
   - Try transferring `₹99,999,999` to confirm the database rejects it (`Insufficient balance`) and rolls back.
4. **Statement & Reports:** Check account `100001` in **Statement** and view `Audit log (balance changes)` in **Reports**.
5. **Loans:** View `v_active_loans`, record a repayment, or calculate monthly EMI using `fn_loan_emi`.
