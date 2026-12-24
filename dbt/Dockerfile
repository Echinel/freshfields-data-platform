FROM python:3.12-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends libltdl7 libkrb5-3 libgssapi-krb5-2 \
 && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir "dbt-sqlserver[mssql]==1.12.2"
ENV DBT_PROFILES_DIR=/app
WORKDIR /app
