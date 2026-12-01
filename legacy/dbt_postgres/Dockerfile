# dbt runner cho DWH IOC (Postgres). Chạy: docker compose --profile tools run --rm dbt <lệnh>
FROM python:3.11-slim
RUN pip install --no-cache-dir "dbt-core==1.10.23" "dbt-postgres==1.10.2" \
 && useradd -m -u 1000 dbt
WORKDIR /usr/app
USER 1000
ENTRYPOINT ["dbt"]
