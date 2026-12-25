"""Daily FreshFields pipeline: check files, load raw, build staging, build warehouse."""
from datetime import timedelta

import pendulum
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

PROJECT = "/opt/project"
VENV = "/home/airflow/pipeline-venv/bin"
DBT = f"cd {PROJECT}/dbt && {VENV}/dbt build"

with DAG(
    dag_id="freshfields_daily",
    schedule="0 5 * * *",                      # 05:00 UK time, ahead of the 06:00 target
    start_date=pendulum.datetime(2026, 12, 1, tz="Europe/London"),
    catchup=False,                             # don't run all the missed past days
    max_active_runs=1,                         # never two loads at once
    default_args={"retries": 2, "retry_delay": timedelta(minutes=2)},
    tags=["freshfields"],
) as dag:
    check_files = BashOperator(
        task_id="check_source_files",
        bash_command=f'test "$(ls {PROJECT}/data/*.csv | wc -l)" -eq 15',
    )
    load_raw = BashOperator(
        task_id="load_raw",
        bash_command=f"cd {PROJECT} && {VENV}/python src/load_raw.py",
    )
    build_staging = BashOperator(
        task_id="dbt_build_staging",
        bash_command=f"{DBT} --select staging --indirect-selection cautious",
    )
    build_warehouse = BashOperator(
        task_id="dbt_build_warehouse",
        bash_command=f"{DBT} --select warehouse",
    )

    check_files >> load_raw >> build_staging >> build_warehouse
