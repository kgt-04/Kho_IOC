# Loader file ngoài (CSV/XLSX) -> raw.ext_<nguon>__<thuc_the>. Chạy: docker compose --profile tools run --rm loader --source demo
FROM python:3.11-slim
RUN pip install --no-cache-dir psycopg2-binary==2.9.10 openpyxl==3.1.5 pyyaml==6.0.2 && useradd -m -u 1000 loader
WORKDIR /app
COPY load_files.py contract_validation.py ./
USER 1000
ENTRYPOINT ["python", "/app/load_files.py"]
