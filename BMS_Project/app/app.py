"""
Bank Management System - Streamlit Web Application for MySQL (`bank_db`).
Run with:
    streamlit run app.py

All monetary mutations (deposit, withdrawal, transfer) execute through stored
procedures (`sp_deposit`, `sp_withdraw`, `sp_transfer`) so database triggers,
CHECK constraints, audit logging, and ACID ROLLBACK guarantees remain active.
"""
import os
import pandas as pd
import streamlit as st
import mysql.connector
from mysql.connector import Error

st.set_page_config(
    page_title="Bank Management System",
    page_icon="🏦",
    layout="wide",
    initial_sidebar_state="expanded",
)

# ---------- Sidebar: Database Connection Settings ----------
st.sidebar.title("🏦 Bank Management System")

host = st.sidebar.text_input("DB Host", os.getenv("BANK_DB_HOST", "localhost"))
user = st.sidebar.text_input("DB User", os.getenv("BANK_DB_USER", "root"))
password = st.sidebar.text_input(
    "DB Password", os.getenv("BANK_DB_PASSWORD", ""), type="password"
)


def connect():
    """Open a MySQL connection to `bank_db` using sidebar credentials."""
    return mysql.connector.connect(
        host=host, user=user, password=password, database="bank_db"
    )


def fetch(sql, params=None):
    """Execute a SELECT query and return results as a pandas DataFrame."""
    conn = connect()
    cur = conn.cursor()
    try:
        cur.execute(sql, params or ())
        rows = cur.fetchall()
        cols = [c[0] for c in cur.description] if cur.description else []
        return pd.DataFrame(rows, columns=cols)
    finally:
        cur.close()
        conn.close()


def safe_fetch(sql, params=None):
    """Execute a SELECT query safely, returning (df, error_message)."""
    try:
        return fetch(sql, params), None
    except Error as e:
        return pd.DataFrame(), e.msg


def execute(sql, params=None, proc=False):
    """Execute an INSERT/UPDATE/DELETE or stored procedure with commit/rollback."""
    conn = connect()
    cur = conn.cursor()
    try:
        if proc:
            cur.callproc(sql, params or ())
        else:
            cur.execute(sql, params or ())
        conn.commit()
        return True, "Done"
    except Error as e:
        conn.rollback()
        return False, e.msg
    finally:
        cur.close()
        conn.close()


def show_result(ok, msg, success_text):
    """Display standardized database success or rejection feedback."""
    if ok:
        st.success(success_text)
    else:
        st.error(f"Rejected by database: {msg}")


# ---------- Sidebar Navigation & Connection Check ----------
page = st.sidebar.radio(
    "Navigation",
    ["Dashboard", "Customers", "Accounts", "Transactions", "Statement", "Loans", "Reports"],
)

try:
    test_conn = connect()
    test_conn.close()
    st.sidebar.success(f"Connected as `{user}`")
except Error as e:
    st.error(
        f"Cannot connect to `bank_db` on `{host}` as `{user}`: {e.msg}. "
        "Verify MySQL is running and check the sidebar credentials."
    )
    st.stop()


# ---------- 1. Dashboard ----------
if page == "Dashboard":
    st.title("Dashboard")

    # KPI queries (COUNT / SUM aggregates). safe_fetch returns the error text instead of
    # crashing, so a restricted DB user sees a warning.
    cust_df, e1 = safe_fetch("SELECT COUNT(*) AS cnt FROM customer")
    acc_df, e2 = safe_fetch("SELECT COUNT(*) AS cnt FROM account WHERE status = 'Active'")
    # Sum only Active accounts so this card agrees with the branch chart below (v_branch_summary
    # also counts Active accounts only).
    bal_df, e3 = safe_fetch("SELECT COALESCE(SUM(balance), 0) AS total FROM account WHERE status = 'Active'")
    loan_df, e4 = safe_fetch("SELECT COUNT(*) AS cnt FROM loan WHERE status = 'Approved'")

    if any([e1, e2, e3, e4]):
        st.warning(
            f"Some dashboard metrics are restricted for user `{user}`: {e1 or e2 or e3 or e4}"
        )
    else:
        # One card per KPI.
        c1, c2, c3, c4 = st.columns(4)
        c1.metric("Total Customers", int(cust_df.iat[0, 0]))
        c2.metric("Active Accounts", int(acc_df.iat[0, 0]))
        c3.metric("Total Active Balance", f"₹{float(bal_df.iat[0, 0]):,.2f}")
        c4.metric("Approved Loans", int(loan_df.iat[0, 0]))

    # Left: balance per branch from the view v_branch_summary. Right: the 8 newest ledger rows.
    col_left, col_right = st.columns([3, 2])
    with col_left:
        st.subheader("Total Active Balance by Branch")
        branch_df, b_err = safe_fetch(
            "SELECT branch_name, total_accounts, total_balance FROM v_branch_summary"
        )
        if b_err:
            st.info(f"Branch summary unavailable for `{user}`: {b_err}")
        elif not branch_df.empty:
            chart_df = branch_df.copy()
            chart_df["total_balance"] = chart_df["total_balance"].astype(float)
            st.bar_chart(chart_df.set_index("branch_name")["total_balance"])

    with col_right:
        st.subheader("Recent Transactions")
        recent_df, r_err = safe_fetch(
            "SELECT txn_id, account_no, txn_type, amount, txn_time "
            "FROM transactions ORDER BY txn_id DESC LIMIT 8"
        )
        if r_err:
            st.info(f"Recent transactions unavailable for `{user}`: {r_err}")
        else:
            st.dataframe(recent_df, width="stretch", hide_index=True)


# ---------- 2. Customers (CRUD + Search) ----------
elif page == "Customers":
    st.title("Customers")

    # Search box: one parameterized LIKE query over name, city, phone and PAN (%s placeholders
    # also prevent SQL injection).
    search_q = st.text_input(
        "Search customers (by name, city, phone, or PAN)", placeholder="e.g., Aarav, Pune, ABCPS..."
    ).strip()

    if search_q:
        like = f"%{search_q}%"
        cust_table, err = safe_fetch(
            "SELECT customer_id, first_name, last_name, dob, phone, email, address, city, pan_no "
            "FROM customer "
            "WHERE first_name LIKE %s OR last_name LIKE %s OR city LIKE %s OR phone LIKE %s OR pan_no LIKE %s "
            "ORDER BY customer_id",
            (like, like, like, like, like),
        )
    else:
        cust_table, err = safe_fetch(
            "SELECT customer_id, first_name, last_name, dob, phone, email, address, city, pan_no "
            "FROM customer ORDER BY customer_id"
        )

    if err:
        st.error(f"Cannot load customer directory: {err}")
    else:
        st.dataframe(cust_table, width="stretch", hide_index=True)

    # CRUD tabs: INSERT (add), UPDATE (edit) and DELETE. Foreign keys are ON DELETE RESTRICT, so
    # a customer who still owns accounts or loans cannot be deleted.
    tab_add, tab_edit, tab_del = st.tabs(
        ["Add Customer", "Update Customer", "Delete Customer"]
    )

    with tab_add:
        with st.form("add_customer"):
            a, b = st.columns(2)
            fn = a.text_input("First Name *")
            ln = b.text_input("Last Name *")
            dob = a.date_input(
                "Date of Birth *",
                value=pd.Timestamp("2000-01-01"),
                min_value=pd.Timestamp("1930-01-01"),
                max_value=pd.Timestamp.today(),
            )
            phone = b.text_input("Phone (10+ digits) *")
            email = a.text_input("Email *")
            city = b.text_input("City *")
            addr = a.text_input("Address *")
            pan = b.text_input("PAN Number (10 chars) *", max_chars=10)

            if st.form_submit_button("Add Customer"):
                fields = [fn.strip(), ln.strip(), phone.strip(), email.strip(), addr.strip(), city.strip(), pan.strip()]
                if any(not f for f in fields):
                    st.warning("All fields marked with * are required.")
                else:
                    ok, msg = execute(
                        "INSERT INTO customer (first_name,last_name,dob,phone,email,address,city,pan_no) "
                        "VALUES (%s,%s,%s,%s,%s,%s,%s,%s)",
                        (fn.strip(), ln.strip(), dob, phone.strip(), email.strip(), addr.strip(), city.strip(), pan.strip().upper()),
                    )
                    show_result(ok, msg, f"Customer {fn.strip()} {ln.strip()} added successfully.")

    with tab_edit:
        if err or cust_table.empty:
            st.info("No customers available to update.")
        else:
            options = {
                f"{r.customer_id} — {r.first_name} {r.last_name} ({r.city})": r
                for r in cust_table.itertuples()
            }
            selected_label = st.selectbox("Select Customer to Update", list(options))
            sel = options[selected_label]
            with st.form("edit_customer"):
                a, b = st.columns(2)
                new_phone = a.text_input("Phone", value=sel.phone)
                new_email = b.text_input("Email", value=sel.email)
                new_addr = a.text_input("Address", value=sel.address)
                new_city = b.text_input("City", value=sel.city)
                if st.form_submit_button("Save Changes"):
                    if any(not v.strip() for v in [new_phone, new_email, new_addr, new_city]):
                        st.warning("Phone, email, address, and city cannot be empty.")
                    else:
                        ok, msg = execute(
                            "UPDATE customer SET phone=%s, email=%s, address=%s, city=%s WHERE customer_id=%s",
                            (new_phone.strip(), new_email.strip(), new_addr.strip(), new_city.strip(), int(sel.customer_id)),
                        )
                        show_result(ok, msg, f"Customer #{sel.customer_id} updated.")

    with tab_del:
        if err or cust_table.empty:
            st.info("No customers available.")
        else:
            del_options = {
                f"{r.customer_id} — {r.first_name} {r.last_name}": int(r.customer_id)
                for r in cust_table.itertuples()
            }
            del_label = st.selectbox("Select Customer to Delete", list(del_options), key="del_cust_sel")
            st.caption("Customers with existing accounts or loans are protected by `ON DELETE RESTRICT` foreign keys.")
            if st.button("Delete Selected Customer", type="secondary"):
                ok, msg = execute("DELETE FROM customer WHERE customer_id=%s", (del_options[del_label],))
                show_result(ok, msg, f"Customer #{del_options[del_label]} deleted.")


# ---------- 3. Accounts ----------
elif page == "Accounts":
    st.title("Accounts")

    # The account list comes from the view v_customer_accounts (customer + account + branch
    # JOIN), optionally filtered by status.
    status_filter = st.selectbox("Filter by Status", ["All", "Active", "Frozen", "Closed"])
    if status_filter == "All":
        acc_table, err = safe_fetch("SELECT * FROM v_customer_accounts ORDER BY account_no")
    else:
        acc_table, err = safe_fetch(
            "SELECT * FROM v_customer_accounts WHERE status = %s ORDER BY account_no",
            (status_filter,),
        )

    if err:
        st.error(f"Cannot load accounts: {err}")
    else:
        st.dataframe(acc_table, width="stretch", hide_index=True)

    col1, col2 = st.columns(2)
    with col1:
        # Open a new account (INSERT into account). It starts with a zero balance and is funded
        # through a deposit.
        st.subheader("Open a New Account")
        cust_list, c_err = safe_fetch("SELECT customer_id, first_name, last_name FROM customer ORDER BY customer_id")
        branch_list, b_err = safe_fetch("SELECT branch_id, branch_name, city FROM branch ORDER BY branch_id")

        if c_err or b_err:
            st.info("Account opening requires read access to `customer` and `branch` tables.")
        else:
            with st.form("open_account"):
                cust_map = {f"{r.customer_id} — {r.first_name} {r.last_name}": int(r.customer_id) for r in cust_list.itertuples()}
                branch_map = {f"{r.branch_id} — {r.branch_name} ({r.city})": int(r.branch_id) for r in branch_list.itertuples()}
                c_choice = st.selectbox("Customer", list(cust_map))
                b_choice = st.selectbox("Branch", list(branch_map))
                atype = st.selectbox("Account Type", ["Savings", "Current"])
                if st.form_submit_button("Open Account"):
                    ok, msg = execute(
                        "INSERT INTO account (customer_id, branch_id, account_type, balance, opened_on) "
                        "VALUES (%s, %s, %s, 0.00, CURDATE())",
                        (cust_map[c_choice], branch_map[b_choice], atype),
                    )
                    show_result(ok, msg, "Account opened with ₹0.00 balance. Use Transactions > Deposit to fund it.")

    with col2:
        # Freeze or close an account (UPDATE account.status). The trigger then blocks
        # transactions on accounts that are not Active.
        st.subheader("Update Account Status")
        all_acc, a_err = safe_fetch("SELECT account_no, customer, status, balance FROM v_customer_accounts ORDER BY account_no")
        if a_err or all_acc.empty:
            st.info("No accounts available to manage.")
        else:
            with st.form("update_acc_status"):
                acc_map = {
                    f"{r.account_no} — {r.customer} [{r.status}]": int(r.account_no)
                    for r in all_acc.itertuples()
                }
                acc_sel = st.selectbox("Select Account", list(acc_map))
                new_status = st.selectbox("New Status", ["Active", "Frozen", "Closed"])
                if st.form_submit_button("Update Status"):
                    ok, msg = execute(
                        "UPDATE account SET status = %s WHERE account_no = %s",
                        (new_status, acc_map[acc_sel]),
                    )
                    show_result(ok, msg, f"Account {acc_map[acc_sel]} status updated to {new_status}.")


# ---------- 4. Transactions ----------
elif page == "Transactions":
    st.title("Transactions")

    # Build the account dropdown from the view so users pick an account instead of typing a
    # number.
    acc_df, acc_err = safe_fetch(
        "SELECT account_no, customer, account_type, balance, status "
        "FROM v_customer_accounts ORDER BY account_no"
    )
    acc_options = {}
    if not acc_err and not acc_df.empty:
        acc_options = {
            f"{r.account_no} — {r.customer} ({r.account_type} | ₹{float(r.balance):,.2f} | {r.status})": int(r.account_no)
            for r in acc_df.itertuples()
        }

    # Helper: dropdown of accounts, with a number box as a fallback if the list cannot be
    # loaded.
    def account_picker(label, key, default_idx=0):
        if acc_options:
            labels = list(acc_options)
            idx = min(default_idx, len(labels) - 1)
            choice = st.selectbox(label, labels, index=idx, key=key)
            return acc_options[choice]
        return int(st.number_input(label, min_value=100001, step=1, key=key, value=100001 + default_idx))

    # All three tabs call stored procedures, so the triggers (overdraft check, balance update,
    # audit log) always run.
    tab1, tab2, tab3 = st.tabs(["Deposit", "Withdraw", "Transfer"])

    with tab1:
        d_acc = account_picker("Select Account", "d_acc", 0)
        d_amt = st.number_input("Amount (₹)", min_value=1.0, value=500.0, step=100.0, key="d_amt")
        if st.button("Deposit", type="primary"):
            ok, msg = execute("sp_deposit", (d_acc, d_amt), proc=True)
            show_result(ok, msg, f"₹{d_amt:,.2f} deposited into account {d_acc}.")
            if ok:
                new_bal, _ = safe_fetch("SELECT balance FROM account WHERE account_no=%s", (d_acc,))
                if not new_bal.empty:
                    st.info(f"Updated balance for {d_acc}: ₹{float(new_bal.iat[0, 0]):,.2f}")

    with tab2:
        w_acc = account_picker("Select Account", "w_acc", 0)
        w_amt = st.number_input("Amount (₹)", min_value=1.0, value=500.0, step=100.0, key="w_amt")
        if st.button("Withdraw", type="primary"):
            ok, msg = execute("sp_withdraw", (w_acc, w_amt), proc=True)
            show_result(ok, msg, f"₹{w_amt:,.2f} withdrawn from account {w_acc}.")
            if ok:
                new_bal, _ = safe_fetch("SELECT balance FROM account WHERE account_no=%s", (w_acc,))
                if not new_bal.empty:
                    st.info(f"Updated balance for {w_acc}: ₹{float(new_bal.iat[0, 0]):,.2f}")

    with tab3:
        a, b = st.columns(2)
        with a:
            t_from = account_picker("From Account", "t_from", 0)
        with b:
            t_to = account_picker("To Account", "t_to", 1)
        t_amt = st.number_input("Transfer Amount (₹)", min_value=1.0, value=500.0, step=100.0, key="t_amt")
        if st.button("Transfer", type="primary"):
            # sp_transfer runs as one ACID transaction: debit and credit together, or ROLLBACK
            # if any step fails.
            ok, msg = execute("sp_transfer", (t_from, t_to, t_amt), proc=True)
            show_result(
                ok,
                msg,
                f"₹{t_amt:,.2f} transferred from {t_from} to {t_to}. Both accounts updated.",
            )
            if ok:
                b_df, _ = safe_fetch(
                    "SELECT account_no, balance FROM account WHERE account_no IN (%s, %s) ORDER BY account_no",
                    (t_from, t_to),
                )
                if not b_df.empty:
                    st.dataframe(b_df, width="stretch", hide_index=True)

    st.caption(
        "A rejected transaction (for example, insufficient balance or inactive account) changes nothing: "
        "the database rolls it back."
    )


# ---------- 5. Statement ----------
elif page == "Statement":
    st.title("Account Statement")
    # Statement: account details come from v_customer_accounts, the history from
    # v_account_statement.
    acc_no = int(st.number_input("Account Number", min_value=1, step=1, value=100001))

    acct_df, err = safe_fetch(
        "SELECT customer, account_type, balance, status, branch_name "
        "FROM v_customer_accounts WHERE account_no = %s",
        (acc_no,),
    )
    if err:
        st.error(f"Error loading account: {err}")
    elif acct_df.empty:
        st.warning(f"No account found with number {acc_no}.")
    else:
        row = acct_df.iloc[0]
        c1, c2, c3, c4 = st.columns(4)
        c1.metric("Account Holder", row["customer"])
        c2.metric("Account Type", row["account_type"])
        c3.metric("Current Balance", f"₹{float(row['balance']):,.2f}")
        c4.metric("Status", row["status"])

        stmt_df, s_err = safe_fetch(
            "SELECT txn_id, txn_type, amount, txn_time, description "
            "FROM v_account_statement WHERE account_no = %s ORDER BY txn_time DESC, txn_id DESC",
            (acc_no,),
        )
        if s_err:
            st.error(f"Error loading statement: {s_err}")
        elif stmt_df.empty:
            st.info("No transactions recorded for this account yet.")
        else:
            st.dataframe(stmt_df, width="stretch", hide_index=True)


# ---------- 6. Loans ----------
elif page == "Loans":
    st.title("Loans & EMI Calculator")

    # Loan tabs: view approved loans (v_active_loans), manage status, apply, record repayments,
    # and the EMI calculator.
    tab_active, tab_all, tab_apply, tab_repay, tab_emi = st.tabs(
        ["Active Loans (View)", "All Loans & Status", "Apply for Loan", "Record Repayment", "EMI Calculator"]
    )

    with tab_active:
        st.subheader("Approved Loans with Monthly EMI & Repayments")
        df_active, err = safe_fetch("SELECT * FROM v_active_loans ORDER BY loan_id")
        if err:
            st.error(err)
        else:
            st.dataframe(df_active, width="stretch", hide_index=True)

    with tab_all:
        st.subheader("All Loan Applications")
        df_all, err = safe_fetch(
            "SELECT l.loan_id, CONCAT(c.first_name,' ',c.last_name) AS customer, "
            "b.branch_name, l.loan_type, l.principal, l.interest_rate, l.tenure_months, l.status, l.applied_on "
            "FROM loan l JOIN customer c ON l.customer_id=c.customer_id "
            "JOIN branch b ON l.branch_id=b.branch_id ORDER BY l.loan_id"
        )
        if err:
            st.error(err)
        else:
            st.dataframe(df_all, width="stretch", hide_index=True)
            if not df_all.empty:
                c1, c2 = st.columns(2)
                with c1:
                    with st.form("update_loan_status"):
                        loan_map = {
                            f"Loan #{r.loan_id} — {r.customer} ({r.loan_type} | {r.status})": int(r.loan_id)
                            for r in df_all.itertuples()
                        }
                        l_sel = st.selectbox("Select Loan", list(loan_map))
                        new_l_status = st.selectbox("Update Status To", ["Approved", "Rejected", "Closed", "Pending"])
                        # UPDATE: move a loan between Pending, Approved, Rejected and Closed.
                        if st.form_submit_button("Update Loan Status"):
                            ok, msg = execute(
                                "UPDATE loan SET status=%s WHERE loan_id=%s",
                                (new_l_status, loan_map[l_sel]),
                            )
                            show_result(ok, msg, f"Loan #{loan_map[l_sel]} updated to {new_l_status}.")
                with c2:
                    rej_df = df_all[df_all["status"] == "Rejected"]
                    st.markdown("**Delete Rejected Loan Application**")
                    if rej_df.empty:
                        st.info("No rejected loans currently pending cleanup.")
                    else:
                        rej_map = {
                            f"Loan #{r.loan_id} — {r.customer} ({r.loan_type})": int(r.loan_id)
                            for r in rej_df.itertuples()
                        }
                        rej_sel = st.selectbox("Select Rejected Loan", list(rej_map))
                        # DELETE: only rejected applications can be removed (the SQL also checks
                        # status = 'Rejected').
                        if st.button("Delete Rejected Loan"):
                            ok, msg = execute(
                                "DELETE FROM loan WHERE loan_id=%s AND status='Rejected'",
                                (rej_map[rej_sel],),
                            )
                            show_result(ok, msg, f"Rejected loan #{rej_map[rej_sel]} deleted.")

    with tab_apply:
        st.subheader("Submit New Loan Application")
        c_df, ce = safe_fetch("SELECT customer_id, first_name, last_name FROM customer ORDER BY customer_id")
        b_df, be = safe_fetch("SELECT branch_id, branch_name FROM branch ORDER BY branch_id")
        if ce or be:
            st.info("Loan application requires access to `customer` and `branch` tables.")
        else:
            with st.form("apply_loan"):
                a, b = st.columns(2)
                c_map = {f"{r.customer_id} — {r.first_name} {r.last_name}": int(r.customer_id) for r in c_df.itertuples()}
                b_map = {f"{r.branch_id} — {r.branch_name}": int(r.branch_id) for r in b_df.itertuples()}
                cust_c = a.selectbox("Customer", list(c_map))
                br_c = b.selectbox("Branch", list(b_map))
                ltype = a.selectbox("Loan Type", ["Home", "Car", "Education", "Personal"])
                principal = b.number_input("Principal (₹)", min_value=1000.0, value=250000.0, step=10000.0)
                rate = a.number_input("Interest Rate (% p.a.)", min_value=1.0, max_value=30.0, value=9.0, step=0.25)
                tenure = b.number_input("Tenure (Months)", min_value=6, max_value=360, value=60, step=6)
                # INSERT a new loan with status Pending; it is approved or rejected later.
                if st.form_submit_button("Submit Application"):
                    ok, msg = execute(
                        "INSERT INTO loan (customer_id, branch_id, loan_type, principal, interest_rate, tenure_months, status, applied_on) "
                        "VALUES (%s, %s, %s, %s, %s, %s, 'Pending', CURDATE())",
                        (c_map[cust_c], b_map[br_c], ltype, principal, rate, int(tenure)),
                    )
                    show_result(ok, msg, "Loan application submitted with Pending status.")

    with tab_repay:
        st.subheader("Record a Loan Repayment")
        with st.form("loan_payment"):
            lid = st.number_input("Loan ID", min_value=1, step=1, value=1)
            amt = st.number_input("Repayment Amount (₹)", min_value=1.0, value=5000.0, step=500.0)
            # INSERT into loan_payment. The trigger trg_loan_payment_before_insert rejects
            # payments on loans that are not Approved.
            if st.form_submit_button("Record Payment"):
                ok, msg = execute(
                    "INSERT INTO loan_payment (loan_id, amount, paid_on) VALUES (%s, %s, CURDATE())",
                    (int(lid), amt),
                )
                show_result(ok, msg, f"Repayment of ₹{amt:,.2f} recorded for Loan #{int(lid)}.")
        st.caption("Trigger `trg_loan_payment_before_insert` blocks repayments on Pending, Rejected, or Closed loans.")

    with tab_emi:
        st.subheader("Interactive EMI Calculator (`fn_loan_emi`)")
        p = st.number_input("Principal (₹)", min_value=1000.0, value=500000.0, step=10000.0)
        r = st.number_input("Interest Rate (% per year)", min_value=0.0, value=9.0, step=0.25)
        m = st.number_input("Tenure (months)", min_value=1, value=60, step=6)
        # The EMI formula lives in the database function fn_loan_emi, so the app and the view
        # v_active_loans use the same calculation.
        emi_df, emi_err = safe_fetch("SELECT fn_loan_emi(%s, %s, %s) AS emi", (p, r, int(m)))
        if emi_err:
            st.error(emi_err)
        else:
            emi_val = float(emi_df.iat[0, 0])
            total_pay = emi_val * int(m)
            c1, c2, c3 = st.columns(3)
            c1.metric("Monthly EMI", f"₹{emi_val:,.2f}")
            c2.metric("Total Payable", f"₹{total_pay:,.2f}")
            c3.metric("Total Interest", f"₹{max(0.0, total_pay - p):,.2f}")


# ---------- 7. Reports ----------
else:
    st.title("Reports")
    # Each report is one SQL query (JOIN, GROUP BY / HAVING, subqueries, a view, the audit
    # table); the SQL is shown above the result.
    reports = {
        "Total balance per branch (View)": "SELECT * FROM v_branch_summary",
        "Customers with more than one account (GROUP BY + HAVING)": (
            "SELECT c.customer_id, CONCAT(c.first_name,' ',c.last_name) AS customer, "
            "COUNT(*) AS accounts, SUM(a.balance) AS total_balance "
            "FROM customer c JOIN account a ON c.customer_id = a.customer_id "
            "GROUP BY c.customer_id, customer HAVING COUNT(*) > 1"
        ),
        "Top 5 customers by total balance": (
            "SELECT CONCAT(c.first_name,' ',c.last_name) AS customer, SUM(a.balance) AS total_balance "
            "FROM customer c JOIN account a ON c.customer_id = a.customer_id "
            "GROUP BY c.customer_id, customer ORDER BY total_balance DESC LIMIT 5"
        ),
        "Customers with no loan (Subquery)": (
            "SELECT customer_id, CONCAT(first_name,' ',last_name) AS customer, city "
            "FROM customer WHERE customer_id NOT IN (SELECT customer_id FROM loan) "
            "ORDER BY customer_id"
        ),
        "Accounts above average balance (Scalar Subquery)": (
            "SELECT a.account_no, CONCAT(c.first_name,' ',c.last_name) AS customer, a.account_type, a.balance "
            "FROM account a JOIN customer c ON a.customer_id = c.customer_id "
            "WHERE a.balance > (SELECT AVG(balance) FROM account) ORDER BY a.balance DESC"
        ),
        "Transaction summary by type": (
            "SELECT txn_type, COUNT(*) AS count, SUM(amount) AS total "
            "FROM transactions GROUP BY txn_type ORDER BY total DESC"
        ),
        "Employees by branch": (
            "SELECT e.emp_id, e.emp_name, e.role, e.salary, b.branch_name, b.city "
            "FROM employee e JOIN branch b ON e.branch_id = b.branch_id ORDER BY b.branch_id, e.emp_id"
        ),
        "Audit log (balance changes)": "SELECT * FROM audit_log ORDER BY log_id DESC LIMIT 50",
    }
    choice = st.selectbox("Choose a Report", list(reports))
    st.code(reports[choice], language="sql")
    rep_df, rep_err = safe_fetch(reports[choice])
    if rep_err:
        st.error(f"Cannot run report: {rep_err}")
    else:
        st.dataframe(rep_df, width="stretch", hide_index=True)