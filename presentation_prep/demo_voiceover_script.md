# 4-Minute Timed Demo & Voiceover Script (Bank Management System)

**Presenters:** Chirag Jindani (`24AI020`) & Dhanalakshmi T. (`24AI101`)  
**Setup Before Recording:**
1. Ensure MySQL is running (`brew services start mysql`).
2. Reset to clean sample data so balances start fresh:
   ```bash
   cd /Users/cjdj/Downloads/DBMS/BMS_Project
   mysql -u root < sql/01_schema.sql
   mysql -u root < sql/02_sample_data.sql
   mysql -u root < sql/04_advanced.sql
   ```
3. Start the Streamlit app in one terminal:
   ```bash
   /Users/cjdj/Downloads/DBMS/.venv/bin/streamlit run /Users/cjdj/Downloads/DBMS/BMS_Project/app/app.py
   ```
4. Keep another terminal ready with `mysql -u root --table bank_db` open, plus `screenshots/er_diagram.png` open in Preview.

---

## [0:00 – 0:45] Part 1: Introduction & Objectives (Member 1 — Chirag)
- **On Screen:** Slide 1 → Slide 2 (or README overview).
- **Voiceover:**
  > "Hello everyone. We are Chirag Jindani (`24AI020`) and Dhanalakshmi T. (`24AI101`), and this is our DBMS course project: the **Bank Management System (`bank_db`)**, built with MySQL and a Python Streamlit web front end.
  > Traditional flat-file banking records suffer from data redundancy, inconsistent updates, and partial failure during money transfers. Our goal was to engineer a Third Normal Form relational database where integrity, concurrency safety, and auditing are enforced directly at the database engine level."

---

## [0:45 – 1:40] Part 2: Database Design, ER Diagram & Normalization (Member 1 or 2)
- **On Screen:** Show `BMS_Project/screenshots/er_diagram.png`.
- **Voiceover:**
  > "Here is our Entity-Relationship diagram. We modeled 7 core entities—`branch`, `employee`, `customer`, `account`, `transactions`, `loan`, and `loan_payment`—alongside a trigger-maintained `audit_log` table.
  > Let's trace the cardinalities: one `branch` employs many `employee`s, hosts many `account`s, and sanctions many `loan`s. One `customer` owns multiple `account`s and applies for multiple `loan`s. Each `account` records many `transactions`, and each `loan` receives multiple `loan_payment`s.
  > Our schema satisfies **1NF** (all atomic attributes), **2NF** (single-attribute primary keys with zero partial dependencies), and **3NF** (all non-key attributes depend strictly on their table's primary key—for instance, branch city and IFSC are stored once in `branch` and referenced via `branch_id`)."

---

## [1:40 – 2:30] Part 3: Live SQL Implementation & Queries (Member 2 — Dhanalakshmi)
- **On Screen:** Terminal running `mysql -u root --table bank_db`.
- **Click/Type Actions & Voiceover:**
  1. Run: `SHOW FULL TABLES;`
     > "Here in MySQL, `bank_db` contains our 8 base tables and 4 pre-joined views."
  2. Run a multi-table JOIN + aggregate query:
     ```sql
     SELECT b.branch_name, COUNT(a.account_no) AS accounts, SUM(a.balance) AS total_balance
     FROM branch b JOIN account a ON b.branch_id = a.branch_id
     WHERE a.status = 'Active' GROUP BY b.branch_name ORDER BY total_balance DESC;
     ```
     > "This multi-table `JOIN` with `GROUP BY` and `SUM` computes active account balances per branch."
  3. Run a subquery:
     ```sql
     SELECT customer_id, CONCAT(first_name,' ',last_name) AS customer
     FROM customer WHERE customer_id NOT IN (SELECT customer_id FROM loan);
     ```
     > "And this nested subquery identifies customers who currently hold no loans."

---

## [2:30 – 3:45] Part 4: Live Streamlit Application Demo (Both Members)
- **On Screen:** Browser at `http://localhost:8501`.
- **Click-by-Click Steps & Voiceover:**
  1. **Dashboard:**
     > "Opening our Streamlit web app connected to `bank_db`, the **Dashboard** displays live KPIs—15 customers, 18 accounts (16 active), total deposits, and 5 approved loans—along with our branch balance chart and recent transactions."
  2. **Customers:**
     - Click **Customers** in the sidebar. Type `Aarav` in the search box, then clear it. Briefly show the `Add Customer` / `Update Customer` tabs.
     > "On the **Customers** page, staff can search records and perform validated Create, Update, and Delete operations protected by `UNIQUE` and `FOREIGN KEY` constraints."
  3. **Transactions (ACID Demo):**
     - Click **Transactions** -> **Transfer** tab.
     - Keep From: `100001 (Aarav Sharma — ₹45,000.00)` and To: `100002 (Diya Verma — ₹82,000.50)`.
     - Enter `5000` in **Transfer Amount (₹)** -> click **Transfer**.
     > "Now let's test an ACID fund transfer using our stored procedure `sp_transfer`. Transferring ₹5,000 from account 100001 to 100002 locks both rows, inserts `TRANSFER_OUT` and `TRANSFER_IN`, and triggers `trg_txn_after_insert` so 100001 drops to ₹40,000 and 100002 rises to ₹87,000.50 together."
     - Next, change **Transfer Amount (₹)** to `99999999` -> click **Transfer**.
     > "Now if we attempt an overdraft transfer of ₹99,999,999, `trg_txn_before_insert` raises `Insufficient balance`, `sp_transfer` executes `ROLLBACK`, and neither balance changes."
  4. **Statement & Reports (Audit Trail):**
     - Click **Statement** → show account `100001` now has the `TRANSFER_OUT` row of `5000.00`.
     - Click **Reports** → select **`Audit log (balance changes)`** from the dropdown.
     > "Under **Reports**, selecting the **Audit log** shows that `trg_account_audit` automatically recorded both balance transitions with timestamps and user identity."
  5. **Loans:**
     - Click **Loans** → show `Active Loans (View)` (`v_active_loans`), then click **EMI Calculator** tab.
     > "Finally, the **Loans** module uses `v_active_loans`, enforces repayment validation via trigger, and computes monthly EMIs using our deterministic SQL function `fn_loan_emi`."

---

## [3:45 – 4:10] Part 5: Wrap-Up
- **Voiceover:**
  > "To summarize, our Bank Management System combines a 3NF MySQL schema, stored-procedure ACID transactions, triggers, views, and role-based user privileges with an intuitive Streamlit interface. Thank you for watching!"
