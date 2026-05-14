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
    docker exec -it airflow-airflow-worker-1 sh -c "rm /tmp/processed_transactions.txt" 

Para apagar o Processed_transactions.txt da pasta /tmp/:
    docker exec -it airflow-airflow-worker-1 ls -la /tmp/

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

OBS: Indico sempre verificar as informações, comandos e links aqui escritos. Também pode ser que contenha pontos de melhoria, verificar e validar é recomendado. Alguns arquivos são salvos na pasta /tmp no container, eles podem ser perder se o docker for reiniciado.