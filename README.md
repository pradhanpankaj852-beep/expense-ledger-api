# SplitEase — Expense & Settlement Ledger API

A RESTful backend API built with **Python, FastAPI, Pydantic, and MySQL** to manage group expenses, split balances, and debt settlements with strict financial accuracy and database-level auditing.

---

## Key Features

- **Exact Financial Precision:** Uses MySQL `DECIMAL` types for all monetary amounts to avoid floating-point rounding errors.
- **Automated Audit Trail:** Implements a MySQL `TRIGGER` that automatically logs expense and settlement changes into an audit table.
- **Atomic Debt Settlement:** Executes debt settlements through a transactional MySQL `STORED PROCEDURE` (`settle_debt`) to keep balances consistent.
- **Real-Time Balance & Leaderboard Analytics:** Uses a MySQL `VIEW` for live net group balances and SQL window functions (`RANK()`) to rank member spending and contributions.
- **Interactive API Docs:** Automatic request validation via Pydantic (`ExpenseRequest`, `SettleRequest`) and interactive testing through Swagger UI (`/docs`).

---

## Tech Stack

- **Backend:** Python, FastAPI, Pydantic, Uvicorn
- **Database:** MySQL (Triggers, Stored Procedures, Views, Window Functions, Foreign Keys)
- **Tools:** Git, GitHub, Swagger / OpenAPI

---

## Project Structure

```text
expense-ledger-api/
├── ledger_api.py      # FastAPI application and REST API endpoints
├── ledger_db.py       # MySQL database connection and query execution helpers
├── schema.sql         # Relational tables, trigger, settle_debt procedure, and balance view
├── requirements.txt   # Python dependencies
└── screenshots/       # Swagger UI and API response screenshots