# dbt trên Trino (lakehouse). Chạy: docker compose --profile tools run --rm dbt-trino <lệnh>
FROM python:3.11-slim
RUN pip install --no-cache-dir "dbt-core==1.12.7" "dbt-trino==1.12.0" \
 && useradd -m -u 1000 dbt
WORKDIR /usr/app
USER 1000
ENTRYPOINT ["dbt"]
