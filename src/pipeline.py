
import logging
import os
import sys
from pathlib import Path

import pandas as pd
import psycopg2
from dotenv import load_dotenv
from psycopg2.extras import execute_values

# Project paths
BASE_DIR = Path(__file__).resolve().parent.parent
SQL_DIR = BASE_DIR / "sql"
DATA_FILE = BASE_DIR / "raw_data" / "Northwind_errors.csv"
LOG_DIR = BASE_DIR / "logs"

# Load environment variables
load_dotenv(BASE_DIR / ".env")

# Logging
LOG_DIR.mkdir(exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(message)s",
    handlers=[
        logging.FileHandler(
            LOG_DIR / "pipeline.log",
            encoding="utf-8"
        ),
        logging.StreamHandler(sys.stdout)
    ],
    force=True
)

logger = logging.getLogger(__name__)


def execute_sql_file(cursor, filename):
    """Execute a SQL script from the project's SQL directory."""

    sql_file = SQL_DIR / filename

    if not sql_file.is_file():
        raise FileNotFoundError(f"SQL file not found: {sql_file}")

    with sql_file.open("r", encoding="utf-8") as file:
        cursor.execute(file.read())

    logger.info("Executed %s", filename)


def main():
    connection = None
    cursor = None

    try:
        # Validate configuration
        required_settings = ["POSTGRES_PASSWORD"]

        missing = [
            key for key in required_settings
            if not os.getenv(key)
        ]

        if missing:
            raise ValueError(
                f"Missing environment settings: {', '.join(missing)}"
            )

        if not DATA_FILE.is_file():
            raise FileNotFoundError(
                f"CSV file not found: {DATA_FILE}"
            )

        # Read CSV and preserve original values
        df = pd.read_csv(
            DATA_FILE,
            encoding="iso-8859-1",
            dtype=str,
            keep_default_na=False
        )

        logger.info(
            "Read %s CSV records with %s columns",
            len(df),
            len(df.columns)
        )

        # Connect to PostgreSQL
        connection = psycopg2.connect(
            host=os.getenv("POSTGRES_HOST", "localhost"),
            port=os.getenv("POSTGRES_PORT", "5433"),
            database=os.getenv("POSTGRES_DB", "northwind_db"),
            user=os.getenv("POSTGRES_USER", "northwind_user"),
            password=os.getenv("POSTGRES_PASSWORD")
        )

        cursor = connection.cursor()

        # Stage 1: Create raw table if it does not exist
        execute_sql_file(cursor, "01_create_raw_table.sql")

        # Stage 2: Raw ingestion
        cursor.execute("TRUNCATE TABLE public.tblnorthwind;")

        columns = ", ".join(
            f'"{column}"' for column in df.columns
        )

        insert_query = f"""
            INSERT INTO public.tblnorthwind ({columns})
            VALUES %s
        """

        records = [
            tuple(row)
            for row in df.itertuples(index=False, name=None)
        ]

        execute_values(
            cursor,
            insert_query,
            records,
            page_size=500
        )

        logger.info(
            "Loaded %s records into raw table",
            len(records)
        )

        # Stage 3: Landing transformation
        execute_sql_file(cursor, "02_create_landing_table.sql")

        # Stage 4: Record-count validation
        execute_sql_file(cursor, "03_validate_record_counts.sql")

        # Stage 5: Error-table creation
        execute_sql_file(cursor, "04_create_error_table.sql")

        # Stage 6: Data-quality checks
        execute_sql_file(cursor, "05_quality_checks.sql")

        # Stage 7: Fact-table creation
        execute_sql_file(cursor, "06_create_fact_table.sql")

        # Final reconciliation
        cursor.execute("""
            SELECT
                (SELECT COUNT(*) FROM public.tblnorthwind),
                (SELECT COUNT(*) FROM public.land_tblnorthwind),
                (SELECT COUNT(*) FROM public.tblnorthwind_error),
                (SELECT COUNT(*) FROM public.fct_tblnorthwind)
        """)

        raw_count, landing_count, error_count, fact_count = (
            cursor.fetchone()
        )

        if raw_count != landing_count:
            raise RuntimeError(
                "Raw and landing record counts do not match"
            )

        if landing_count != error_count + fact_count:
            raise RuntimeError(
                "Landing reconciliation failed"
            )

        logger.info(
            "Reconciliation passed | Raw: %s | Landing: %s | "
            "Rejected: %s | Fact: %s",
            raw_count,
            landing_count,
            error_count,
            fact_count
        )

        connection.commit()
        logger.info("Pipeline completed successfully")

        return 0

    except Exception:
        if connection:
            connection.rollback()

        logger.exception(
            "Pipeline failed; transaction rolled back"
        )
        return 1

    finally:
        if cursor:
            cursor.close()

        if connection:
            connection.close()


if __name__ == "__main__":
    sys.exit(main())
