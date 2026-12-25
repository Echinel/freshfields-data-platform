FROM apache/airflow:3.3.2-python3.12
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends libltdl7 libkrb5-3 libgssapi-krb5-2 \
 && rm -rf /var/lib/apt/lists/*
USER airflow
# dbt and the loader get their own environment, so they can't clash with Airflow's packages
RUN python -m venv /home/airflow/pipeline-venv \
 && PIP_USER=false /home/airflow/pipeline-venv/bin/pip install --no-cache-dir \
    "dbt-sqlserver[mssql]==1.12.2" "pymssql==2.3.2"
