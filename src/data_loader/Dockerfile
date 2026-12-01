# Loader file ngoài (CSV/XLSX) -> landing S3 (file gốc bất biến) -> iceberg.raw.ext_<nguồn>__<thực_thể> qua Trino.
# Chạy: docker compose --profile tools --profile lakehouse run --rm loader --source demo --dir /data/samples/demo
FROM python:3.11-slim
RUN pip install --no-cache-dir openpyxl==3.1.5 pyyaml==6.0.2 trino==0.340.0 boto3==1.44.5 \
 && useradd -m -u 1000 loader
WORKDIR /app
COPY load_files.py contract_validation.py landing_store.py lakehouse_writer.py ./
USER 1000
ENTRYPOINT ["python", "/app/load_files.py"]
