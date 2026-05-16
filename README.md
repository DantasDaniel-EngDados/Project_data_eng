Este projeto de estudo simula uma plataforma local de engenharia de dados voltada para prevenção de fraudes em transações financeiras. A solução usa Docker, Airflow, PostgreSQL e Terraform para criar um ambiente totalmente local, com ingestão de arquivos CSV, carga em camadas, limpeza de dados, aplicação de regras de fraude e preparação de dados analíticos para consumo no Power BI.
O fluxo principal começa com a chegada de arquivos brutos em CSV, que são carregados para uma tabela de estágio no PostgreSQL e depois tratados para uma tabela raw tipada. Em seguida, os dados passam por uma etapa de limpeza e padronização, depois por regras que geram sinais e um score de risco, e por fim são organizados em tabelas analíticas para visualização no Power BI.

--------------------------------

Sistema Operacional:

    Windows

Usando venv:

    .venv\Scripts\Activate.ps1

Versão Python:

    Python version 3.10.0

-------------------------------

Para iniciar o terraform:

    Em /terraform/:
        terraform init
        terraform apply

Para destruir o terraform:

    terraform destroy

Para iniciar o airflow:

    Em /airflow/:
        docker-compose build --no-cache
        docker-compose up airflow-init
        docker-compose up -d

Para verificar o processed_transactions.txt na pasta /tmp/:

     docker exec -it airflow-airflow-worker-1 ls -la /tmp/

Para apagar o Processed_transactions.txt da pasta /tmp/:

    docker exec -it airflow-airflow-worker-1 sh -c "rm /tmp/processed_transactions.txt"

Comandos para usar no venv: #OBS: Pode faltar algum comando ou ter mais que o necessário dependendo da máquina, mas tentei se o mais completo possível.

    pip install apache-airflow==2.10.0
    pip install --upgrade pip setuptools wheel
    pip install apache-airflow apache-airflow-providers-postgres

-----------------------------------

Arquivos a serem criados: #Preencher conforme estabeleceu as informações

    /terraform/terraform.tfvars
        postgres_password = ""
        postgres_user     = ""
        postgres_db       = ""
        accept_eula = ""
        hostvar     = ""

        porta_interna = 
        porta_externa = 

    /terraform/variables.tf
        variable "porta_interna" {
        type    = number
        default = 5432
        }
        variable "porta_externa" {
        type    = number
        default = 5432
        }
        variable "postgres_password" {
        type      = string
        sensitive = true
        }
        variable "postgres_user" {
        type    = string
        default = "postgres"
        }
        variable "postgres_db" {
        type    = string
        default = "postgres"
        }
        variable "hostvar" {
        type    = string
        default = "postgres"
        }

    /airflow/.env: #Preencher conforme estabeleceu as informações

        POSTGRES_HOST=
        POSTGRES_PORT=
        POSTGRES_USER=
        POSTGRES_PASSWORD=
        POSTGRES_DB=
        AIRFLOW_WWW_USER_USERNAME=
        AIRFLOW_WWW_USER_PASSWORD=
        AIRFLOW_ADMIN_USERNAME=
        AIRFLOW_ADMIN_FIRSTNAME=
        AIRFLOW_ADMIN_LASTNAME=""
        AIRFLOW_ADMIN_EMAIL=""
        AIRFLOW_ADMIN_PASSWORD=
        AIRFLOW__WEBSERVER__SECRET_KEY=
    
    /airflow/DAGs/configPy.py: #Preencher conforme estabeleceu as informações

        dbname=
        user=
        password=
        host=
        port=

Caso seja preciso estabelecer conexão do airflow com o banco de dados postgres criado pelo terraform:
    No UI do airflow:

        Admin -> Connections:
            conn_id: tente usar o => postgres_default
            #Não encontrei comandos para verificar isso via CMD que funcionaram

-------------------------------

Views para rodar diretamente no SQL: #No meu caso uso o Dbeaver.

View 1:
analytics.vw_fraud_transactions_detail
Objetivo: entregar uma visão detalhada, linha a linha, pronta para tabela no Power BI.

    CREATE SCHEMA IF NOT EXISTS analytics;

    CREATE OR REPLACE VIEW analytics.vw_fraud_transactions_detail AS
    SELECT
        fs.transaction_id,
        fs.customer_id,
        fs.transaction_datetime,
        DATE(fs.transaction_datetime) AS transaction_date,
        EXTRACT(HOUR FROM fs.transaction_datetime) AS transaction_hour,
        fs.amount,
        fs.merchant,
        fs.transaction_type,
        fs.channel,
        fs.device_id,
        fs.ip_address,
        fs.city,
        fs.state,
        fs.status,
        fs.has_chargeback,
        fs.is_international,
        fs.rule_chargeback,
        fs.rule_international,
        fs.rule_high_amount,
        fs.rule_shared_device,
        fs.rule_velocity_5min,
        fs.risk_score,
        fs.risk_level,
        CASE
            WHEN fs.risk_level = 'high' THEN 'High Risk'
            WHEN fs.risk_level = 'medium' THEN 'Medium Risk'
            ELSE 'Low Risk'
        END AS risk_label,
        CASE
            WHEN fs.has_chargeback = true THEN 'Chargeback'
            WHEN fs.rule_high_amount = true THEN 'High Amount'
            WHEN fs.rule_shared_device = true THEN 'Shared Device'
            WHEN fs.rule_velocity_5min = true THEN 'Velocity'
            WHEN fs.rule_international = true THEN 'International'
            ELSE 'No Strong Signal'
        END AS primary_signal
    FROM analytics.fraud_signals fs;

View 2:
analytics.vw_fraud_summary
Objetivo: entregar uma visão agregada para KPIs e gráficos.

    CREATE SCHEMA IF NOT EXISTS analytics;

    CREATE OR REPLACE VIEW analytics.vw_fraud_summary AS
    SELECT
        DATE(transaction_datetime) AS transaction_date,
        channel,
        state,
        status,
        risk_level,
        COUNT(*) AS total_transactions,
        SUM(amount) AS total_amount,
        SUM(CASE WHEN has_chargeback = true THEN 1 ELSE 0 END) AS chargeback_count,
        SUM(CASE WHEN has_chargeback = true THEN amount ELSE 0 END) AS chargeback_amount,
        SUM(CASE WHEN is_international = true THEN 1 ELSE 0 END) AS international_count,
        SUM(CASE WHEN rule_high_amount = true THEN 1 ELSE 0 END) AS high_amount_count,
        SUM(CASE WHEN rule_shared_device = true THEN 1 ELSE 0 END) AS shared_device_count,
        SUM(CASE WHEN rule_velocity_5min = true THEN 1 ELSE 0 END) AS velocity_count,
        AVG(risk_score) AS avg_risk_score,
        ROUND(
            100.0 * SUM(CASE WHEN has_chargeback = true THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0),
            2
        ) AS chargeback_rate_pct,
        ROUND(
            100.0 * SUM(CASE WHEN risk_level = 'high' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0),
            2
        ) AS high_risk_rate_pct
    FROM analytics.fraud_signals
    GROUP BY
        DATE(transaction_datetime),
        channel,
        state,
        status,
        risk_level;


View 3:
analytics.vw_data_quality_summary
Objetivo: mostrar a qualidade da carga e o efeito da limpeza.

    CREATE SCHEMA IF NOT EXISTS analytics;

    CREATE OR REPLACE VIEW analytics.vw_data_quality_summary AS
    WITH stage_stats AS (
        SELECT
            COUNT(*) AS stage_total_rows,
            SUM(CASE WHEN NULLIF(transaction_id, '') IS NULL THEN 1 ELSE 0 END) AS null_transaction_id,
            SUM(CASE WHEN NULLIF(customer_id, '') IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
            SUM(CASE WHEN NULLIF(transaction_datetime, '') IS NULL THEN 1 ELSE 0 END) AS null_transaction_datetime,
            SUM(CASE WHEN NULLIF(amount, '') IS NULL THEN 1 ELSE 0 END) AS null_amount,
            SUM(CASE WHEN NULLIF(device_id, '') IS NULL THEN 1 ELSE 0 END) AS null_device_id,
            SUM(CASE WHEN NULLIF(status, '') IS NULL THEN 1 ELSE 0 END) AS null_status
        FROM raw.transactions_stage
    ),
    raw_stats AS (
        SELECT
            COUNT(*) AS raw_total_rows,
            COUNT(DISTINCT transaction_id) AS raw_distinct_transactions,
            SUM(CASE WHEN has_chargeback = true THEN 1 ELSE 0 END) AS raw_chargeback_rows
        FROM raw.transactions
    ),
    trusted_stats AS (
        SELECT
            COUNT(*) AS trusted_total_rows
        FROM trusted.transactions_clean
    )
    SELECT
        s.stage_total_rows,
        r.raw_total_rows,
        t.trusted_total_rows,
        r.raw_distinct_transactions,
        r.raw_chargeback_rows,
        s.null_transaction_id,
        s.null_customer_id,
        s.null_transaction_datetime,
        s.null_amount,
        s.null_device_id,
        s.null_status,
        (s.stage_total_rows - r.raw_total_rows) AS rows_not_loaded_to_raw,
        (r.raw_total_rows - t.trusted_total_rows) AS rows_not_promoted_to_trusted
    FROM stage_stats s
    CROSS JOIN raw_stats r
    CROSS JOIN trusted_stats t;

Gráfico extraido do Power BI:

    /PDF/:

OBS: Indico sempre verificar as informações, comandos e links aqui escritos. Também pode ser que contenha pontos de melhoria, verificar e validar é recomendado. Alguns arquivos são salvos na pasta /tmp no container, eles podem ser perder se o docker for reiniciado.