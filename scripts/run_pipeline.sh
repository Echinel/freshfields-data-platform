#!/usr/bin/env bash
# Run the FreshFields pipeline:  bash scripts/run_pipeline.sh [--generate]
set -euo pipefail

cd "$(dirname "$0")/.."                  # always work from the project folder
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*"
ROOT="$(pwd -W 2>/dev/null || pwd)"      # Windows-style path for Docker
command -v docker >/dev/null || PATH="$PATH:/c/Program Files/Docker/Docker/resources/bin"

mkdir -p logs
LOG="logs/pipeline_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG") 2>&1             # show output and save it

STEP="startup"
step() { STEP="$1"; echo; echo "[$(date '+%H:%M:%S')] $STEP"; }
finish() {
    code=$?
    if [ "$code" -eq 0 ]; then echo "PIPELINE SUCCEEDED in ${SECONDS}s"
    else echo "PIPELINE FAILED at step: $STEP (exit code $code). See $LOG"; fi
}
trap finish EXIT

step "Start SQL Server"
docker compose up -d sqlserver      # Airflow is not needed for a manual run

step "Wait for the database"
ready=""
for attempt in $(seq 1 30); do
    if docker exec freshfields-sql bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -d FreshFields -Q "SELECT 1"' >/dev/null 2>&1; then
        ready="yes"; break
    fi
    sleep 5
done
[ -n "$ready" ] || { echo "Database not ready after 30 attempts"; exit 1; }

if [ "${1:-}" = "--generate" ] || [ ! -f data/inventory.csv ]; then
    step "Generate source data"
    docker run --rm -v "$ROOT":/app -w /app python:3.12-slim python src/generate_data.py
fi

step "Load raw layer"
docker run --rm --network container:freshfields-sql --env-file .env -v "$ROOT":/app -w /app \
    python:3.12-slim bash -c "pip install -q pymssql==2.3.2 && python src/load_raw.py"

step "Build and test with dbt"
docker run --rm --network container:freshfields-sql --env-file .env -v "$ROOT/dbt":/app \
    freshfields-dbt dbt build
