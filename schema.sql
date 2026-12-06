CREATE DATABASE IF NOT EXISTS expense_ledger_db;
USE expense_ledger_db;

CREATE TABLE users (
    user_id INT PRIMARY KEY,
    name VARCHAR(255),
    email VARCHAR(255) UNIQUE,
    upi_id VARCHAR(255)
);

CREATE TABLE expense_group (
    group_id INT PRIMARY KEY,
    group_name VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE expenses (
    expense_id INT PRIMARY KEY AUTO_INCREMENT,
    group_id INT,
    paid_by INT,
    amount DECIMAL(10, 2) CHECK (amount > 0),
    category ENUM('FOOD', 'RENT', 'UTILITIES', 'TRAVEL', 'OTHER') NOT NULL,
    description VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (group_id) REFERENCES expense_group(group_id),
    FOREIGN KEY (paid_by) REFERENCES users(user_id)
);

CREATE TABLE expense_splits (
    split_id INT PRIMARY KEY AUTO_INCREMENT,
    expense_id INT NOT NULL,
    user_id INT NOT NULL,
    owed_amount DECIMAL(10, 2) NOT NULL CHECK (owed_amount > 0),
    is_settled BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (expense_id) REFERENCES expenses(expense_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

CREATE TABLE audit_logs (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    expense_id INT NOT NULL,
    action_type VARCHAR(50) NOT NULL,
    old_amount DECIMAL(10, 2),
    new_amount DECIMAL(10, 2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //
CREATE TRIGGER trg_audit_expense_update
AFTER UPDATE ON expenses
FOR EACH ROW
BEGIN
    IF OLD.amount <> NEW.amount THEN
        INSERT INTO audit_logs (expense_id, action_type, old_amount, new_amount)
        VALUES (OLD.expense_id, 'AMOUNT_UPDATE', OLD.amount, NEW.amount);
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE PROCEDURE settle_debt(IN p_split_id INT, IN p_user_id INT)
BEGIN
    DECLARE v_settled BOOLEAN;
    DECLARE v_owner INT;

    START TRANSACTION;

    SELECT user_id, is_settled INTO v_owner, v_settled
    FROM expense_splits
    WHERE split_id = p_split_id
    FOR UPDATE;

    IF v_owner IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Split ID not found.';
    ELSEIF v_owner <> p_user_id THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not own this split.';
    ELSEIF v_settled = TRUE THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Split is already settled.';
    ELSE
        UPDATE expense_splits SET is_settled = TRUE WHERE split_id = p_split_id;
        COMMIT;
    END IF;
END //
DELIMITER ;

CREATE VIEW vw_user_balances AS
SELECT
    u.user_id,
    u.name,
    COALESCE(p.total_paid, 0.00) AS total_paid,
    COALESCE(o.unsettled_owed, 0.00) AS unsettled_owed,
    (COALESCE(p.total_paid, 0.00) - COALESCE(o.unsettled_owed, 0.00)) AS net_balance
FROM users u
LEFT JOIN (
    SELECT paid_by, SUM(amount) AS total_paid
    FROM expenses
    GROUP BY paid_by
) p ON u.user_id = p.paid_by
LEFT JOIN (
    SELECT user_id, SUM(owed_amount) AS unsettled_owed
    FROM expense_splits
    WHERE is_settled = FALSE
    GROUP BY user_id
) o ON u.user_id = o.user_id;