from fastapi import fastAPI, HTTPexception
from psycopg.rows import dict_row 


from app.database import get_connection

app = FastAPI(
    title="SeatLock",
    description="Ticket reservation and concurrency engineering lab",
    version="0.1.0"
)


@app.get("/")
def root():
    return {"message":"Seatlock API is running"}


@app.get("/health")
def health_check():
    with get_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT 1")
            cur.fetchone()

    return {
        "status": "healthy",
        "database": "connected"
    }


@app.get("/events")
def get_events():
    with get_connection() as conn:
        with conn.cursor(row_factory=dict_row) as cur:
            cur.execute("SELECT * FROM events")
            return cur.fetchall()


