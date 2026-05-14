FROM apache/airflow:3.0.2

USER root

# Cria diretório e instala redis-tools
RUN mkdir -p /mnt/leituras && \
    mkdir -p /opt/sql && \
    mkdir -p /tmp && \
    apt-get update && \
    apt-get install -y redis-tools && \
    apt-get clean && rm -rf /var/lib/apt/lists/*
    
COPY ./sql/ddl/01_raw_transactions.sql /opt/sql
COPY ./sql/ddl/02_copy.sql /opt/sql
COPY ./sql/ddl/03_truncate_transactions_stage.sql /opt/sql
COPY ./sql/ddl/04_copy_transactions_stage.sql /opt/sql
COPY ./sql/clean_transactions.sql /opt/sql
COPY ./sql/fraud_rules.sql /opt/sql

USER airflow

