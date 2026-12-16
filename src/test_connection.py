import os
import psycopg2
from dotenv import load_dotenv

load_dotenv()

try:
    connection = psycopg2.connect(
        host="localhost",
        port=5433,
        database="northwind_db",
        user="northwind_user",
        password=os.getenv("POSTGRES_PASSWORD")
    )

    cursor = connection.cursor()
    cursor.execute("SELECT version();")

    print("Database connection successful!")
    print(cursor.fetchone()[0])

    cursor.close()
    connection.close()

except Exception as error:
    print("Database connection failed:")
    print(error)