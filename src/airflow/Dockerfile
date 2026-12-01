# Airflow điều phối lakehouse (pha 07b): Cosmos (dbt từng model = 1 task) + OpenLineage + loader file.
# - Môi trường Airflow: cài theo constraints chính thức của Airflow 3.4.0 (python 3.11).
# - Môi trường công cụ /opt/venv: dbt-core + dbt-trino + loader (boto3/trino/openpyxl) tách riêng để KHÔNG
#   xung đột phiên bản với constraints của Airflow (vd boto3 1.44.5 > 1.43.117 trong constraints).
FROM apache/airflow:slim-3.4.0-python3.11
ARG AIRFLOW_VERSION=3.4.0
USER root
COPY venv-constraints.txt /tmp/venv-constraints.txt
RUN python -m venv /opt/venv \
 && /opt/venv/bin/pip install --no-cache-dir --constraint /tmp/venv-constraints.txt \
      dbt-core==1.12.7 dbt-trino==1.12.0 trino==0.340.0 boto3==1.44.5 openpyxl==3.1.5 pyyaml==6.0.3 \
 && chmod -R a+rX /opt/venv
USER airflow
RUN pip install --no-cache-dir \
      --constraint "https://raw.githubusercontent.com/apache/airflow/constraints-${AIRFLOW_VERSION}/constraints-3.11.txt" \
      apache-airflow==${AIRFLOW_VERSION} \
      astronomer-cosmos==1.16.0 \
      apache-airflow-providers-openlineage==2.21.0 \
      apache-airflow-providers-postgres==7.1.1 \
      pyyaml
COPY --chown=airflow:0 entrypoint.sh /entrypoint.sh
EXPOSE 8085
ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]
