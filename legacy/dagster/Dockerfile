# Dagster điều phối lakehouse: dbt-trino (asset + test thành asset check), loader file, bảo trì Iceberg.
FROM python:3.11-slim
RUN pip install --no-cache-dir \
      dagster==1.13.30 dagster-webserver==1.13.30 dagster-postgres==0.29.30 dagster-dbt==0.29.30 \
      dbt-core==1.12.7 dbt-trino==1.12.0 \
      trino==0.340.0 boto3==1.44.5 openpyxl==3.1.5 pyyaml==6.0.2 \
 && useradd -m -u 1000 dagster \
 && mkdir -p /opt/dagster_home /opt/orchestration && chown -R 1000:1000 /opt/dagster_home
ENV DAGSTER_HOME=/opt/dagster_home
COPY dagster.yaml /opt/dagster_home/dagster.yaml
COPY workspace.yaml /opt/orchestration/workspace.yaml
COPY ioc_orchestration /opt/orchestration/ioc_orchestration
COPY entrypoint.sh /entrypoint.sh
USER 1000
EXPOSE 3070
ENTRYPOINT ["/bin/sh", "/entrypoint.sh"]
