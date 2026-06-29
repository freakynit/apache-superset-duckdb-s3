FROM apache/superset:4.1.1

USER root

# Install DuckDB and SQLAlchemy driver
RUN pip install duckdb==1.1.3
RUN pip install duckdb-engine==0.15.0

# Optional: for spatial/GIS queries
RUN pip install Pillow==12.2.0 --extra spatial

COPY docker-entrypoint.sh /app/docker-entrypoint.sh
RUN chmod +x /app/docker-entrypoint.sh

USER superset
