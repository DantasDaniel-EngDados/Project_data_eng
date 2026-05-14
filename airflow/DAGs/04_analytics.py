from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook
from datetime import datetime, timedelta


def executar_sql_fraude():
    caminho_sql = '/opt/sql/fraud_rules.sql'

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
    dag_id='04_apply_fraud_rules',
    default_args=default_args,
    schedule=None,
    tags=['analytics', 'fraud', 'postgres'],
) as dag:

    aplicar_regras = PythonOperator(
        task_id='executar_sql_fraude',
        python_callable=executar_sql_fraude,
        execution_timeout=timedelta(minutes=3)
    )

    aplicar_regras