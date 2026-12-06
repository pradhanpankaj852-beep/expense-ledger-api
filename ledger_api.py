from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from ledger_db import LedgerDB, SettlementError
from typing import Literal

app = FastAPI(title = "SplitEase Expense & Settlement Ledger API")

class ExpenseRequest(BaseModel):
    group_id : int
    paid_by: int
    amount: float = Field(..., gt = 0)
    category: Literal["FOOD", "RENT", "UTILITIES", "TRAVEL", "OTHER"]
    split_between: list[int] = Field(..., min_length=1)
    description: str

class SettleRequest(BaseModel):
    split_id: int
    user_id: int

@app.post("/expenses", status_code = 201)
def add_expense(payload: ExpenseRequest):
    db = LedgerDB()
    try:
        data = db.create_expense(
            payload.group_id,
            payload.paid_by,
            payload.amount,
            payload.category,
            payload.description,
            payload.split_between,
        )
        return {"message": "Expense recorded and split", "data": data}
    finally:
        db.close()

@app.post("/settlements")
def settle_debt(payload: SettleRequest):
    db = LedgerDB()
    try:
        data = db.settle_split(payload.split_id, payload.user_id)
        return {"message": "Debt settled via stored procedure", "data":data}
    except SettlementError as e:
        raise HTTPException(status_code=400, detail = str(e))
    finally:
        db.close()

@app.get("/groups/{group_id}/analytics")
def group_analytics(group_id: int):
    db = LedgerDB()
    try:
        return db.get_balances_and_leaderboard(group_id)
    finally:
        db.close()