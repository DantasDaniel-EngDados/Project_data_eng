import os
from datetime import datetime, timedelta

from airflow import DAG
from airflow.decorators import task
from airflow.providers.postgres.hooks.postgres import PostgresHook


DATA_PATH = "/mnt/leituras"
SQL_FILE = "/opt/sql/02_copy.sql"
PROCESSED_FILE = "/tmp/processed_transactions.txt"


default_args = {
    "owner": "airflow",
    "start_date": datetime(2025, 9, 1),
    "catchup": False,
}


with DAG(
    dag_id="02_load_raw_transactions_controlled",
    default_args=default_args,
    schedule=None,
    tags=["raw", "ingestion", "postgres", "control"],
) as dag:

    @task(execution_timeout=timedelta(minutes=1))
    def criar_arquivo_controle():
        if not os.path.exists(PROCESSED_FILE):
            with open(PROCESSED_FILE, "w", encoding="utf-8") as f:
                f.write("")

    @task(execution_timeout=timedelta(minutes=1))
    def listar_novos_arquivos():
        all_files = [
            os.path.join(DATA_PATH, fname)
            for fname in os.listdir(DATA_PATH)
            if fname.startswith("transactions") and fname.endswith(".csv")
        ]

        processed = set()
        if os.path.isfile(PROCESSED_FILE):
            with open(PROCESSED_FILE, "r", encoding="utf-8") as f:
                processed = set(line.strip() for line in f if line.strip())

        novos = [f for f in all_files if f not in processed]
        return novos

    @task(execution_timeout=timedelta(minutes=2))
    def processar_arquivo(file_path: str):
        with open(SQL_FILE, "r", encoding="utf-8") as arquivo_sql:
            sql = arquivo_sql.read()

        hook = PostgresHook(postgres_conn_id="postgres_default")
        hook.copy_expert(sql=sql, filename=file_path)

        with open(PROCESSED_FILE, "a", encoding="utf-8") as f:
            f.write(f"{file_path}\n")

    criar = criar_arquivo_controle()
    novos_arquivos = listar_novos_arquivos()
    processar_arquivo.expand(file_path=novos_arquivos)

    criar >> novos_arquivos