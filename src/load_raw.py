"""Load every CSV in data/ into the raw schema. Safe to rerun: each table is replaced."""
import csv
import os
from datetime import datetime, timezone
from pathlib import Path

import pymssql

BATCH = 1000   # SQL Server allows at most 1,000 rows per INSERT ... VALUES


def load_file(cursor, path, loaded_at):
    table = f"[raw].[{path.stem}]"
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = next(reader)
        rows = [(*row, path.name, loaded_at) for row in reader]

    # Everything is text in raw, so bad values are kept for staging to judge
    columns = header + ["_source_file", "_loaded_at"]
    definition = ", ".join(f"[{c}] NVARCHAR(200)" for c in columns)
    cursor.execute(f"IF OBJECT_ID('{table}') IS NULL CREATE TABLE {table} ({definition})")
    cursor.execute(f"TRUNCATE TABLE {table}")

    names = ", ".join(f"[{c}]" for c in columns)
    one_row = "(" + ", ".join(["%s"] * len(columns)) + ")"
    for start in range(0, len(rows), BATCH):
        chunk = rows[start:start + BATCH]
        sql = f"INSERT INTO {table} ({names}) VALUES " + ", ".join([one_row] * len(chunk))
        cursor.execute(sql, tuple(value for row in chunk for value in row))
    return len(rows)


def main():
    files = sorted(Path("data").glob("*.csv"))
    if not files:
        raise SystemExit("No CSV files in data/. Run generate_data.py first.")

    conn = pymssql.connect(server=os.environ.get("SQL_SERVER", "localhost"), port=1433, user="sa",
                           password=os.environ["MSSQL_SA_PASSWORD"], database="FreshFields")
    cursor = conn.cursor()
    cursor.execute("""IF OBJECT_ID('[raw].[load_log]') IS NULL
        CREATE TABLE [raw].[load_log] (file_name NVARCHAR(200), row_count INT,
            status VARCHAR(10), message NVARCHAR(1000), loaded_at DATETIME2(0))""")
    conn.commit()
    log = "INSERT INTO [raw].[load_log] VALUES (%s, %s, %s, %s, %s)"

    loaded_at = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S")
    for path in files:
        try:
            count = load_file(cursor, path, loaded_at)
            cursor.execute(log, (path.name, count, "OK", "", loaded_at))
            conn.commit()     # the table and its log entry succeed together
            print(f"{path.name:28}{count:>8,} rows")
        except Exception as error:
            conn.rollback()   # keep the previous good copy of this table
            cursor.execute(log, (path.name, 0, "FAILED", str(error)[:1000], loaded_at))
            conn.commit()
            raise
    conn.close()


if __name__ == "__main__":
    main()
