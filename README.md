# Dockerized Northwind Data Pipeline with Data Quality Checks

A Python and PostgreSQL ETL pipeline that ingests Northwind CSV data, transforms it into a standardized landing table, applies data-quality validations, separates rejected records, and loads valid records into a fact table.

The project uses Docker Compose to provide a reproducible PostgreSQL environment.

## Project Overview

The pipeline follows a structured ETL process:

1. Read the source CSV file.
2. Create and populate the raw PostgreSQL table.
3. Transform source columns into a standardized landing table.
4. Validate raw and landing record counts.
5. Identify records that fail data-quality rules.
6. Store rejected records with their corresponding error reasons.
7. Load valid records into the fact table.
8. Reconcile record counts and commit the transaction.

## Architecture

```text
Northwind_errors.csv
        |
        v
 Python ETL Pipeline
        |
        v
 Raw Table: tblnorthwind
        |
        v
 Landing Table: land_tblnorthwind
        |
        v
 Record Count Validation
        |
        v
 Data Quality Checks
        |
        +----------------------+
        |                      |
        v                      v
 Error Table              Fact Table
 tblnorthwind_error       fct_tblnorthwind
        |                      |
        v                      v
 Rejected Records         Valid Records
```

## Technology Stack

- Python
- Pandas
- PostgreSQL 16
- Docker and Docker Compose
- SQL
- Psycopg2
- Python-dotenv

## Repository Structure

```text
dockerized_data_pipeline_with_quality_checks/
│
├── raw_data/
│   └── Northwind_errors.csv
│
├── sql/
│   ├── 01_create_raw_table.sql
│   ├── 02_create_landing_table.sql
│   ├── 03_validate_record_counts.sql
│   ├── 04_create_error_table.sql
│   ├── 05_quality_checks.sql
│   └── 06_create_fact_table.sql
│
├── src/
│   ├── pipeline.py
│   └── test_connection.py
│
├── tests/
│   └── test_quality_rules.sql
│
├── logs/
│
├── .env.example
├── .gitignore
├── docker-compose.yml
├── requirements.txt
└── README.md
```

## Prerequisites

Install the following before running the project:

- Git
- Docker Desktop with Docker Compose
- Python 3.10 or later
- A terminal or command-line interface

## Installation and Setup

### 1. Clone the repository

```bash
git clone https://github.com/madhukchandra/dockerized_data_pipeline_with_quality_checks.git
cd dockerized_data_pipeline_with_quality_checks
```

### 2. Configure environment variables

Create your local environment file:

```bash
cp .env.example .env
```

Open `.env` and set your own PostgreSQL password.

The environment configuration includes:

```env
POSTGRES_DB=northwind_db
POSTGRES_USER=northwind_user
POSTGRES_PASSWORD=your_local_password
POSTGRES_HOST=localhost
POSTGRES_PORT=5433
```

Do not commit `.env` or share your database credentials.

### 3. Start PostgreSQL using Docker

```bash
docker compose up -d
```

Check the container:

```bash
docker compose ps
```

Wait until PostgreSQL reports a healthy status before running the pipeline.

### 4. Set up the Python environment

Create a virtual environment:

```bash
python3 -m venv .venv
```

Activate it on macOS or Linux:

```bash
source .venv/bin/activate
```

Install the dependencies:

```bash
pip install -r requirements.txt
```

### 5. Run the ETL pipeline

From the project root:

```bash
python src/pipeline.py
```

The pipeline automatically creates the raw table, ingests the CSV, executes the SQL transformation and validation stages, and loads the final fact table.

Execution logs are written to:

```text
logs/pipeline.log
```

## Data Quality Rules

The pipeline applies the following validation rules:

| Column | Validation rule |
|---|---|
| `orderid` | Must not be NULL or empty |
| `customerid` | Must not be NULL or empty |
| `orderdate` | Must not be earlier than 1990-01-01 |
| `quantity` | Must be numeric, present, and non-negative |
| `supplierscontacttitle` | Must not contain digits only |

Multiple validation failures for a record are combined into its `error_reason` field.

### Additional data handling

- Raw source columns are stored as TEXT to preserve original values.
- Column names are standardized to lowercase.
- Dots are removed from column names.
- Date columns are converted to PostgreSQL DATE types.
- Zero quantity is accepted.
- Negative quantities are rejected.
- The fact table uses a composite primary key on `(orderid, productid)`.

## Automated Quality Tests

Run the SQL quality-rule tests using:

```bash
docker exec -i northwind_project_docker \
  psql -U northwind_user -d northwind_db \
  < tests/test_quality_rules.sql
```

The tests cover valid inputs, invalid inputs, and boundary conditions for identifiers, dates, quantities, and supplier contact titles.

Expected output:

```text
NOTICE: All quality-rule tests passed.
DO
```

## Validation Results

The current source dataset contains 1,000 records.

The successfully executed pipeline produced:

| Table | Record count |
|---|---:|
| `tblnorthwind` | 1,000 |
| `land_tblnorthwind` | 1,000 |
| `tblnorthwind_error` | 15 |
| `fct_tblnorthwind` | 985 |

**Reconciliation:**

```text
Landing Records = Rejected Records + Fact Records

1,000 = 15 + 985
```

There are 16 individual quality violations across 15 rejected records because one record can violate multiple rules.

The pipeline also verifies that raw and landing record counts match.

## Transaction Management and Error Handling

The pipeline executes its database operations within a PostgreSQL transaction.

- Successful execution commits the transaction.
- An exception triggers a rollback.
- Errors are recorded in the pipeline log.
- The final reconciliation prevents successful completion when record counts do not match.

## Stopping the Environment

Stop the PostgreSQL container:

```bash
docker compose down
```

To remove the PostgreSQL container and its stored database volume:

```bash
docker compose down -v
```

**Warning:** The second command permanently removes the database volume and its stored data.

## Future Improvements

Potential extensions include:

- Automated integration tests for the complete pipeline.
- CI/CD integration using GitHub Actions.
- Configurable data-quality rules.
- Pipeline monitoring and execution metrics.
- Incremental data loading.

## Author

Developed as a hands-on data engineering portfolio project demonstrating Python, SQL, PostgreSQL, Docker, ETL automation, and data-quality validation.
