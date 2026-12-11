-- =====================================================
-- BANK MANAGEMENT SYSTEM  |  DBMS Project
-- File: 02_sample_data.sql
-- Purpose: Populates 96 realistic sample records across
--          all 7 base tables (5 branches, 10 employees,
--          15 customers, 18 accounts, 30 transactions,
--          8 loans, 10 loan payments).
-- =====================================================
USE bank_db;

-- 1. Branch records (5 rows)
INSERT INTO branch (branch_name, city, ifsc_code) VALUES
('Wardha Main Branch',   'Wardha',   'BKMS0000001'),
('Nagpur Central',       'Nagpur',   'BKMS0000002'),
('Pune Camp',            'Pune',     'BKMS0000003'),
('Mumbai Fort',          'Mumbai',   'BKMS0000004'),
('Nashik Road',          'Nashik',   'BKMS0000005');

-- 2. Employee records (10 rows)
INSERT INTO employee (emp_name, role, salary, branch_id) VALUES
('Rajesh Kulkarni',  'Manager',      95000, 1),
('Sneha Patil',      'Teller',       32000, 1),
('Amit Deshmukh',    'Loan Officer', 48000, 1),
('Priya Joshi',      'Manager',      98000, 2),
('Rohan Mehta',      'Teller',       31000, 2),
('Kavita Nair',      'Clerk',        27000, 2),
('Sanjay Pawar',     'Manager',      97000, 3),
('Neha Shah',        'Loan Officer', 50000, 3),
('Vikram Singh',     'Manager',      105000, 4),
('Anita Rao',        'Teller',       34000, 5);

-- 3. Customer records (15 rows)
INSERT INTO customer (first_name,last_name,dob,phone,email,address,city,pan_no) VALUES
('Aarav',   'Sharma',   '1995-03-12','9800000001','aarav.sharma@mail.com',  '12 Gandhi Nagar',      'Wardha', 'ABCPS1001A'),
('Diya',    'Verma',    '1998-07-25','9800000002','diya.verma@mail.com',    '45 Civil Lines',       'Nagpur', 'ABCPV1002B'),
('Rahul',   'Gupta',    '1990-11-02','9800000003','rahul.gupta@mail.com',   '7 MG Road',            'Pune',   'ABCPG1003C'),
('Isha',    'Kapoor',   '2000-01-18','9800000004','isha.kapoor@mail.com',   '88 Marine Drive',      'Mumbai', 'ABCPK1004D'),
('Karan',   'Malhotra', '1988-05-30','9800000005','karan.m@mail.com',       '3 College Road',       'Nashik', 'ABCPM1005E'),
('Meera',   'Iyer',     '1993-09-09','9800000006','meera.iyer@mail.com',    '21 Ram Nagar',         'Wardha', 'ABCPI1006F'),
('Arjun',   'Reddy',    '1985-12-14','9800000007','arjun.reddy@mail.com',   '56 Sadar Bazaar',      'Nagpur', 'ABCPR1007G'),
('Sana',    'Khan',     '1997-04-21','9800000008','sana.khan@mail.com',     '9 FC Road',            'Pune',   'ABCPK1008H'),
('Vivek',   'Joshi',    '1992-08-05','9800000009','vivek.joshi@mail.com',   '14 Bandra West',       'Mumbai', 'ABCPJ1009I'),
('Pooja',   'Bansal',   '1999-02-27','9800000010','pooja.bansal@mail.com',  '30 Panchavati',        'Nashik', 'ABCPB1010J'),
('Nikhil',  'Chavan',   '1991-06-16','9800000011','nikhil.chavan@mail.com', '5 Station Road',       'Wardha', 'ABCPC1011K'),
('Riya',    'Bhatt',    '1996-10-03','9800000012','riya.bhatt@mail.com',    '77 Dharampeth',        'Nagpur', 'ABCPB1012L'),
('Aditya',  'Rane',     '1989-03-28','9800000013','aditya.rane@mail.com',   '19 Kothrud',           'Pune',   'ABCPR1013M'),
('Tanvi',   'Desai',    '2001-12-11','9800000014','tanvi.desai@mail.com',   '62 Andheri East',      'Mumbai', 'ABCPD1014N'),
('Manish',  'Yadav',    '1987-07-07','9800000015','manish.yadav@mail.com',  '4 Gangapur Road',      'Nashik', 'ABCPY1015O');

-- 4. Account records (18 rows; account_no runs 100001 to 100018)
INSERT INTO account (customer_id,branch_id,account_type,balance,status,opened_on) VALUES
(1, 1,'Savings', 45000.00,'Active','2022-01-15'),
(2, 2,'Savings', 82000.50,'Active','2021-06-20'),
(3, 3,'Current',250000.00,'Active','2020-03-10'),
(4, 4,'Savings', 15000.00,'Active','2023-02-05'),
(5, 5,'Savings', 62000.75,'Active','2022-08-12'),
(6, 1,'Savings', 28000.00,'Active','2023-05-18'),
(7, 2,'Current',175000.00,'Active','2019-11-30'),
(8, 3,'Savings', 54000.00,'Active','2022-04-22'),
(9, 4,'Current',320000.00,'Active','2018-09-01'),
(10,5,'Savings',  9500.00,'Active','2024-01-09'),
(11,1,'Savings', 36000.00,'Active','2021-12-02'),
(12,2,'Savings', 71000.00,'Frozen','2022-07-14'),
(13,3,'Savings', 48000.25,'Active','2023-09-25'),
(14,4,'Savings', 12000.00,'Active','2024-03-03'),
(15,5,'Current',145000.00,'Active','2020-10-19'),
(1, 1,'Current', 90000.00,'Active','2023-06-01'),
(3, 3,'Savings', 67000.00,'Active','2021-02-11'),
(9, 4,'Savings', 98000.00,'Closed','2019-05-05');

-- 5. Historical transaction records (30 rows)
INSERT INTO transactions (account_no,txn_type,amount,txn_time,description) VALUES
(100001,'DEPOSIT',     10000,'2025-10-01 10:15:00','Cash deposit'),
(100001,'WITHDRAW',     2000,'2025-10-03 14:30:00','ATM withdrawal'),
(100002,'DEPOSIT',     25000,'2025-10-02 11:00:00','Salary credit'),
(100002,'WITHDRAW',     5000,'2025-10-05 16:45:00','ATM withdrawal'),
(100003,'DEPOSIT',    100000,'2025-10-04 09:20:00','Business income'),
(100003,'TRANSFER_OUT', 20000,'2025-10-06 12:00:00','Transfer to 100017'),
(100017,'TRANSFER_IN',  20000,'2025-10-06 12:00:00','Transfer from 100003'),
(100004,'DEPOSIT',      5000,'2025-10-07 10:10:00','Cash deposit'),
(100005,'WITHDRAW',     8000,'2025-10-08 13:25:00','Cheque withdrawal'),
(100005,'DEPOSIT',     15000,'2025-10-09 15:00:00','Cash deposit'),
(100006,'DEPOSIT',      7000,'2025-10-10 11:40:00','Cash deposit'),
(100007,'WITHDRAW',    30000,'2025-10-11 17:00:00','Supplier payment'),
(100007,'DEPOSIT',     60000,'2025-10-12 10:30:00','Client payment'),
(100008,'DEPOSIT',     12000,'2025-10-13 09:55:00','Cash deposit'),
(100008,'WITHDRAW',     4000,'2025-10-14 18:10:00','ATM withdrawal'),
(100009,'DEPOSIT',    150000,'2025-10-15 12:35:00','Business income'),
(100009,'TRANSFER_OUT', 50000,'2025-10-16 14:00:00','Transfer to 100015'),
(100015,'TRANSFER_IN',  50000,'2025-10-16 14:00:00','Transfer from 100009'),
(100010,'DEPOSIT',      3000,'2025-10-17 10:05:00','Cash deposit'),
(100011,'WITHDRAW',     6000,'2025-10-18 16:20:00','ATM withdrawal'),
(100011,'DEPOSIT',     10000,'2025-10-19 11:15:00','Cash deposit'),
(100013,'DEPOSIT',     18000,'2025-10-20 13:45:00','Salary credit'),
(100014,'DEPOSIT',      4000,'2025-10-21 09:30:00','Cash deposit'),
(100015,'WITHDRAW',    25000,'2025-10-22 15:55:00','Vendor payment'),
(100016,'DEPOSIT',     40000,'2025-10-23 10:50:00','Cash deposit'),
(100016,'WITHDRAW',    10000,'2025-10-24 12:40:00','Cash withdrawal'),
(100017,'DEPOSIT',     15000,'2025-10-25 14:15:00','Interest credit'),
(100002,'DEPOSIT',     12000,'2025-10-27 11:25:00','Cash deposit'),
(100004,'WITHDRAW',     2500,'2025-10-28 17:35:00','ATM withdrawal'),
(100006,'WITHDRAW',     3000,'2025-10-30 10:00:00','ATM withdrawal');

-- 6. Loan records (8 rows)
INSERT INTO loan (customer_id,branch_id,loan_type,principal,interest_rate,tenure_months,status,applied_on) VALUES
(1, 1,'Home',      2500000, 8.50,240,'Approved','2023-03-10'),
(3, 3,'Car',        800000, 9.25, 60,'Approved','2022-07-21'),
(5, 5,'Education',  600000, 7.75, 84,'Approved','2023-08-15'),
(7, 2,'Personal',   200000,11.00, 36,'Closed',  '2021-05-02'),
(9, 4,'Home',      4000000, 8.75,300,'Approved','2022-01-18'),
(2, 2,'Personal',   150000,10.50, 24,'Pending', '2025-10-20'),
(8, 3,'Education',  500000, 7.90, 72,'Rejected','2025-09-11'),
(3, 3,'Personal',   300000,10.75, 48,'Approved','2024-02-14');

-- 7. Loan repayment records (10 rows; all against Approved loans)
INSERT INTO loan_payment (loan_id,amount,paid_on) VALUES
(1, 21700,'2025-08-05'),
(1, 21700,'2025-09-05'),
(1, 21700,'2025-10-05'),
(2, 16700,'2025-09-10'),
(2, 16700,'2025-10-10'),
(3,  9400,'2025-09-15'),
(3,  9400,'2025-10-15'),
(5, 33500,'2025-09-01'),
(5, 33500,'2025-10-01'),
(8,  8200,'2025-10-12');
