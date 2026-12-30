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

