from fastapi import fastAPI, HTTPexception
from psycopg.rows import dict_row 


from app.database import get_connection