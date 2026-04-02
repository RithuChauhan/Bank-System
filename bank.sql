mysql> create database bank;
ERROR 1007 (HY000): Can't create database 'bank'; database exists
mysql> use bank;
Database changed
mysql> CREATE TABLE accounts (
    ->     account_id INT PRIMARY KEY,
    ->     name VARCHAR(50),
    ->     balance DECIMAL(10,2)
    -> );
Query OK, 0 rows affected (0.09 sec)

mysql> CREATE TABLE transactions (
    ->     txn_id INT PRIMARY KEY,
    ->     account_id INT,
    ->     amount DECIMAL(10,2),
    ->     txn_type VARCHAR(10),
    ->  txn_date DATETIME,
    ->     FOREIGN KEY (account_id) REFERENCES accounts(account_id)
    -> );
Query OK, 0 rows affected (0.09 sec)

mysql> CREATE TABLE logs (
    ->     log_id INT AUTO_INCREMENT PRIMARY KEY,
    ->     message VARCHAR(255),
    ->     log_time DATETIME
    -> );
Query OK, 0 rows affected (0.06 sec)

mysql> delimiter //
mysql> CREATE TRIGGER trg_log_transaction
    -> AFTER INSERT ON transactions
    -> FOR EACH ROW
    -> BEGIN
    ->     DECLARE msg VARCHAR(255);
    ->
    ->     IF NEW.txn_type = 'Deposit' THEN
    ->         SET msg = CONCAT('Transaction of ', NEW.amount,
    ->                          ' deposited for Account ', NEW.account_id);
    ->     ELSE
    ->         SET msg = CONCAT('Transaction of ', NEW.amount,
    ->                          ' withdrawn from Account ', NEW.account_id);
    ->     END IF;
    ->
    ->     INSERT INTO logs(message, log_time)
    ->     VALUES(msg, NOW());
    -> end//
Query OK, 0 rows affected (0.07 sec)

mysql> delimiter ;
mysql> delimiter //
mysql> CREATE TRIGGER trg_update_balance
    -> AFTER INSERT ON transactions
    -> FOR EACH ROW
    -> BEGIN
    ->     IF NEW.txn_type = 'Deposit' THEN
    ->         UPDATE accounts
    ->         SET balance = balance + NEW.amount
    ->         WHERE account_id = NEW.account_id;
    ->
    ->     ELSEIF NEW.txn_type = 'Withdraw' THEN
    ->         UPDATE accounts
    ->         SET balance = balance - NEW.amount
    ->         WHERE account_id = NEW.account_id;
    ->     END IF;
    -> end//
Query OK, 0 rows affected (0.04 sec)

mysql> delimiter ;
mysql> LOCK TABLES accounts WRITE;
Query OK, 0 rows affected (0.02 sec)

mysql> UPDATE accounts
    -> SET balance = balance - 500
    -> WHERE account_id = 101;
Query OK, 0 rows affected (0.03 sec)
Rows matched: 0  Changed: 0  Warnings: 0

mysql> UNLOCK TABLES;
Query OK, 0 rows affected (0.00 sec)

mysql> delimiter //
mysql> CREATE TRIGGER trg_check_balance
    -> BEFORE INSERT ON transactions
    -> FOR EACH ROW
    -> BEGIN
    ->     DECLARE current_balance DECIMAL(10,2);
    ->
    ->     IF NEW.txn_type = 'Withdraw' THEN
    ->
    ->         SELECT balance INTO current_balance
    ->         FROM accounts
    ->         WHERE account_id = NEW.account_id;
    ->
    ->         IF current_balance < NEW.amount THEN
    ->             SIGNAL SQLSTATE '45000'
    ->             SET MESSAGE_TEXT = 'Insufficient Balance!';
    ->         END IF;
    ->
    ->     END IF;
    -> end//
Query OK, 0 rows affected (0.04 sec)

mysql> delimiter ;
mysql> INSERT INTO accounts VALUES (101, 'Rithu', 1000);
Query OK, 1 row affected (0.01 sec)

mysql> SELECT * FROM accounts;
+------------+-------+---------+
| account_id | name  | balance |
+------------+-------+---------+
|        101 | Rithu | 1000.00 |
+------------+-------+---------+
1 row in set (0.03 sec)

mysql> INSERT INTO transactions
    -> VALUES (1, 101, 500, 'Deposit', NOW());
Query OK, 1 row affected (0.02 sec)

mysql> SELECT * FROM accounts;
+------------+-------+---------+
| account_id | name  | balance |
+------------+-------+---------+
|        101 | Rithu | 1500.00 |
+------------+-------+---------+
1 row in set (0.00 sec)

mysql> SELECT * FROM transactions;
+--------+------------+--------+----------+---------------------+
| txn_id | account_id | amount | txn_type | txn_date            |
+--------+------------+--------+----------+---------------------+
|      1 |        101 | 500.00 | Deposit  | 2026-04-02 21:23:32 |
+--------+------------+--------+----------+---------------------+
1 row in set (0.00 sec)

mysql> SELECT * FROM logs;
+--------+-------------------------------------------------+---------------------+
| log_id | message                                         | log_time            |
+--------+-------------------------------------------------+---------------------+
|      1 | Transaction of 500.00 deposited for Account 101 | 2026-04-02 21:23:32 |
+--------+-------------------------------------------------+---------------------+
1 row in set (0.00 sec)

mysql> INSERT INTO transactions
    -> VALUES (2, 101, 300, 'Withdraw', NOW());
Query OK, 1 row affected (0.01 sec)

mysql> SELECT * FROM accounts;
+------------+-------+---------+
| account_id | name  | balance |
+------------+-------+---------+
|        101 | Rithu | 1200.00 |
+------------+-------+---------+
1 row in set (0.00 sec)

mysql> SELECT * FROM logs;
+--------+--------------------------------------------------+---------------------+
| log_id | message                                          | log_time            |
+--------+--------------------------------------------------+---------------------+
|      1 | Transaction of 500.00 deposited for Account 101  | 2026-04-02 21:23:32 |
|      2 | Transaction of 300.00 withdrawn from Account 101 | 2026-04-02 21:24:05 |
+--------+--------------------------------------------------+---------------------+
2 rows in set (0.01 sec)

mysql> INSERT INTO transactions
    -> VALUES (3, 101, 2000, 'Withdraw', NOW());
ERROR 1644 (45000): Insufficient Balance!
mysql> SELECT * FROM accounts;
+------------+-------+---------+
| account_id | name  | balance |
+------------+-------+---------+
|        101 | Rithu | 1200.00 |
+------------+-------+---------+
1 row in set (0.00 sec)
