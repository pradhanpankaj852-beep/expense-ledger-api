import os
from decimal import Decimal
import mysql.connector

class SettlementError(Exception):
    pass

class LedgerDB:
    def __init__(self):
        self.conn = mysql.connector.connect(
          host = "localhost",
          user = "root",
          password = "DB_PASSWORD",  
          database = "expense_ledger_db"  
        )
        self.cursor = self.conn.cursor()

    def create_expense(self, group_id: int, paid_by: int, amount: float, category: str, description: str, split_between: list[int]):
        share = round(Decimal(str(amount)) / Decimal(len(split_between)), 2)

        self.cursor.execute(
            """
            INSERT INTO expenses (group_id, paid_by, amount, category, description)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (group_id, paid_by, amount, category, description)
        )
        expense_id = self.cursor.lastrowid

        for uid in split_between:
            if uid != paid_by:
                self.cursor.execute(
                    "INSERT INTO expense_splits (expense_id, user_id, owed_amount) VALUES (%s, %s, %s)",
                    (expense_id, uid, share)
                )

        self.conn.commit()
        return{"expense_id": expense_id, "amount": amount, "split_per_person": float(share)}

    def settle_split(self, split_id: int, user_id: int):
        try:
            self.cursor.callproc("settle_debt", [split_id, user_id])
            return {"split_id": split_id, "user_id": user_id, "status": "SETTLED"}
        except mysql.connector.Error as err:
            if err.sqlstate == "45000":
                raise SettlementError(err.msg)
            raise

    def get_balances_and_leaderboard(self, group_id: int):
        self.cursor.execute("SELECT user_id, name, total_paid, unsettled_owed, net_balance FROM vw_user_balances")
        balances = [
            {
                "user_id": r[0],
                "name": r[1],
                "total_paid": float(r[2]),
                "unsettled_owed": float(r[3]),
                "net_balance": float(r[4])
            }
            for r in self.cursor.fetchall()
        ]

        self.cursor.execute(
            """
            SELECT u.name, SUM(e.amount) AS total_spent, RANK() OVER (ORDER BY SUM(e.amount) DESC) AS spender_rank
            FROM users u
            JOIN expenses e ON u.user_id = e.paid_by
            WHERE e.group_id = %s
            GROUP BY u.user_id, u.name
            """,
            (group_id,)
        )
        leaderboard = [
            {"name": r[0], "total_spent": float(r[1]), "rank": int(r[2])}
            for r in self.cursor.fetchall()
        ]
        return {"balances": balances, "leaderboard": leaderboard}

    def close(self):
        self.cursor.close()
        self.conn.close()
