# FreshFields Production Intelligence & Inventory Management Platform

An end-to-end data engineering project that flags raw material shortages and expiry risk **before production is affected**. FreshFields Manufacturing Ltd. is a fictional UK food manufacturer and all data is synthetic.

## The problem

Stock, production, supplier and demand data sat in separate spreadsheets. Shortages were often discovered only as production was about to start, and expiry risk was hard to see.

## What it shows

Figures are for the sample data as at 24 December 2026.

| Measure | Result |
| --- | --- |
| Inventory value (usable stock) | £569.9K |
| Value expiring within 30 days | £79.7K |
| Expired stock value | £4.9K |
| Materials with a forecast shortage (next 14 days) | 3 |
| Production plan attainment | 97.1% |

**Example:** an order for 5,000 units of Chicken & Mushroom Pasta needs 600 kg of chicken. With 450 kg available and 100 kg due in, the platform flags a 50 kg shortage before production starts.

## Architecture

```mermaid
flowchart LR
    A[Python generator] --> B[CSV files]
    B --> C[(raw)]
    C --> D[(staging)]
    D --> E[(warehouse)]
    E --> F[Power BI]
    G[Airflow] -. orchestrates .-> C
    G -.-> D
    G -.-> E
```

**Stack:** Python, SQL Server 2022, dbt, Apache Airflow, Docker, Power BI, Git.

## Highlights

- **Layered warehouse:** `raw` keeps source data as text, `staging` types, de-duplicates and checks it, and `warehouse` holds a star schema.
- **Data quality:** bad transaction rows are quarantined with a reason. Broken reference data fails a dbt test and stops the models that depend on it. Errors are planted in the data to exercise the checks.
- **Shortage logic:** stock is drawn down in planned production order, so two orders can't claim the same material.
- **Incremental loading:** dimension keys stay stable, recent stock facts are reloaded and shortage results are kept by run date. Raw and staging are fully refreshed.
- **Orchestration:** a daily Airflow DAG with task dependencies and retries.

## Dashboards

### Executive Overview
![Executive Overview](images/executive_overview.png)

### Inventory & Stock
![Inventory and Stock](images/inventory_stock.png)

### Expiry & Waste
![Expiry and Waste](images/expiry_waste.png)

### Production & Shortage
![Production and Shortage](images/production_shortage.png)

## Run it yourself

You need Docker Desktop and, for the dashboards, Power BI Desktop. The commands are for Git Bash on Windows.

1. Clone the repository, copy `.env.example` to `.env` and set a strong password.
2. Start the containers and wait until `docker compose ps` shows SQL Server as healthy:

```bash
docker compose up -d --build
```

3. Create the database and schemas:

```bash
MSYS_NO_PATHCONV=1 docker exec -i freshfields-sql bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -S localhost -U sa -P "$MSSQL_SA_PASSWORD"' < sql/01_create_database.sql
```

4. Generate the source data:

```bash
MSYS_NO_PATHCONV=1 docker run --rm -v "$(pwd -W)":/app -w /app python:3.12-slim python src/generate_data.py
```

5. Open `http://localhost:8080` (user `admin`, password shown by `docker compose logs airflow`), switch on `freshfields_daily` and trigger it.
6. Open `powerbi/freshfields.pbix`, enter your database sign-in and refresh.

## Repository guide

| Folder | Contents |
| --- | --- |
| `docs/` | Requirements, data model, source-to-target mapping |
| `src/` | Data generator and raw loader |
| `dbt/` | Staging and warehouse models and tests |
| `airflow/` | Docker image and DAG |
| `scripts/` | Manual pipeline run (first build the image: `docker build -t freshfields-dbt ./dbt`) |
| `sql/` | Setup and checking scripts |
| `powerbi/` | Report and measures |

## Changes from the original brief

- Airflow replaces SQL Server Agent and Python scheduling.
- Inventory value is split by material type, because a raw material can belong to several product categories.
- A "No Expiry" category covers non-perishable packaging.

## Limitations and next steps

- The source data is synthetic and has a fixed run date.
- Airflow runs in `standalone` mode, which is for local development only, and sends no alerts.
- The project connects as `sa`; production would use least-privilege accounts.
- Finished goods stock and warehouse transfers are not simulated.
- A batch that expires before an order starts still counts as available, and overdue purchase orders are ignored.
- Expiry boundary and shortage scenarios are not yet automated tests.
- Stock turnover and on-time production are calculated as measures but not yet shown on a dashboard.