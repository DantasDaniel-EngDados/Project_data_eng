INSERT INTO raw.transactions (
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
SELECT
    NULLIF(transaction_id, ''),
    NULLIF(customer_id, ''),
    NULLIF(transaction_datetime, '')::timestamp,
    NULLIF(amount, '')::numeric(14,2),
    NULLIF(merchant, ''),
    NULLIF(transaction_type, ''),
    NULLIF(channel, ''),
    NULLIF(device_id, ''),
    NULLIF(ip_address, ''),
    NULLIF(city, ''),
    NULLIF(state, ''),
    NULLIF(status, ''),
    NULLIF(has_chargeback, '')::boolean,
    NULLIF(is_international, '')::boolean
FROM raw.transactions_stage
WHERE NULLIF(transaction_id, '') IS NOT NULL
  AND NULLIF(customer_id, '') IS NOT NULL
  AND NULLIF(transaction_datetime, '') IS NOT NULL
  AND NULLIF(amount, '') IS NOT NULL
ON CONFLICT (transaction_id) DO NOTHING;