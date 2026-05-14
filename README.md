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