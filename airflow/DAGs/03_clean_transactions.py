from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook
from datetime import datetime, timedelta


def executar_sql_limpeza():
    caminho_sql = '/opt/sql/clean_transactions.sql'

    with open(caminho_sql, 'r', encoding='utf-8') as arquivo_sql:
        sql = arquivo_sql.read()

    hook = PostgresHook(postgres_conn_id='postgres_default')
    hook.run(sql)


default_args = {
    'owner': 'airflow',
    'start_date': datetime(2025, 9, 1),
    'catchup': False,
}


with DAG(
    dag_id='03_clean_raw_transactions',
    default_args=default_args,
    schedule=None,
    tags=['trusted', 'cleaning', 'postgres'],
) as dag:

    limpar_dados = PythonOperator(
        task_id='executar_sql_limpeza',
        python_callable=executar_sql_limpeza,
        execution_timeout=timedelta(minutes=2)
    )

    limpar_dados