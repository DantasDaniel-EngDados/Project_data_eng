COPY raw.transactions (
    transaction_id,
    customer_id,
    transaction_datetime,
    amount,
    merchant,
    transaction_type,
    channel,
    device_id,
    ip_address,
    city,
    state,
    status,
    has_chargeback,
    is_international
)
FROM STDIN
WITH CSV HEADER DELIMITER ',';