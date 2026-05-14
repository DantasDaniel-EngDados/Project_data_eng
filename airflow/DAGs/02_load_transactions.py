from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook
from datetime import datetime, timedelta
from pathlib import Path


DATA_DIR = Path("/mnt/leituras")
PROCESSED_FILE = Path("/tmp/processed_transactions.txt")

INSERT_SQL_PATH = Path("/opt/sql/02_copy.sql")
TRUNCATE_STAGE_SQL_PATH = Path("/opt/sql/03_truncate_transactions_stage.sql")
COPY_STAGE_SQL_PATH = Path("/opt/sql/04_copy_transactions_stage.sql")


def ler_sql(caminho: Path) -> str:
    if not caminho.exists():
        raise FileNotFoundError(f"Arquivo SQL não encontrado: {caminho}")
    return caminho.read_text(encoding="utf-8")


def listar_arquivos_nao_processados():
    if not DATA_DIR.exists():
        raise FileNotFoundError(f"Diretório de dados não encontrado: {DATA_DIR}")

    PROCESSED_FILE.touch(exist_ok=True)

    processados = set(
        linha.strip()
        for linha in PROCESSED_FILE.read_text(encoding="utf-8").splitlines()
        if linha.strip()
    )

    arquivos_csv = sorted(DATA_DIR.glob("*.csv"))
    pendentes = [arquivo for arquivo in arquivos_csv if arquivo.name not in processados]

    return pendentes


def marcar_arquivo_processado(nome_arquivo: str):
    with PROCESSED_FILE.open("a", encoding="utf-8") as f:
        f.write(f"{nome_arquivo}\n")


def processar_arquivos():
    hook = PostgresHook(postgres_conn_id="postgres_default")

    truncate_sql = ler_sql(TRUNCATE_STAGE_SQL_PATH)
    insert_sql = ler_sql(INSERT_SQL_PATH)
    copy_sql = ler_sql(COPY_STAGE_SQL_PATH)

    arquivos = listar_arquivos_nao_processados()

    if not arquivos:
        print("Nenhum arquivo novo para processar.")
        return

    for arquivo in arquivos:
        if not arquivo.exists():
            raise FileNotFoundError(f"Arquivo CSV não encontrado: {arquivo}")

        print(f"Iniciando processamento do arquivo: {arquivo.name}")

        hook.run(truncate_sql)
        hook.copy_expert(sql=copy_sql, filename=str(arquivo))
        hook.run(insert_sql)

        marcar_arquivo_processado(arquivo.name)

        print(f"Arquivo processado com sucesso: {arquivo.name}")


default_args = {
    "owner": "airflow",
    "start_date": datetime(2025, 9, 1),
    "catchup": False,
}


with DAG(
    dag_id="02_load_raw_transactions_controlled",
    default_args=default_args,
    schedule=None,
    tags=["raw", "postgres", "csv", "controlled"],
) as dag:

    carregar_arquivos = PythonOperator(
        task_id="processar_arquivos_csv",
        python_callable=processar_arquivos,
        execution_timeout=timedelta(minutes=5),
    )

    carregar_arquivos