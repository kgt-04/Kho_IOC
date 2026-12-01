# Superset 6.1.0 (phát hành 07/09/2026) + driver Trino (sqlalchemy) + psycopg2 cho metadata Postgres.
FROM apache/superset:6.1.0
USER root
RUN uv pip install --no-cache --python /app/.venv/bin/python "trino[sqlalchemy]==0.339.0" "psycopg2-binary==2.9.13"
USER superset
