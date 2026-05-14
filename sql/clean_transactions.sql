-- Cria schema trusted se necessário
CREATE SCHEMA IF NOT EXISTS trusted;

-- Cria a tabela trusted.transactions_clean se não existir
CREATE TABLE IF NOT EXISTS trusted.transactions_clean (
    transaction_id        TEXT PRIMARY KEY,
    customer_id           TEXT NOT NULL,
    transaction_datetime  TIMESTAMP,
    amount                NUMERIC(14,2),
    merchant              TEXT,
    transaction_type      TEXT,
    channel               TEXT,
    device_id             TEXT,
    ip_address            TEXT,
    city                  TEXT,
    state                 TEXT,
    status                TEXT,
    has_chargeback        BOOLEAN DEFAULT FALSE,
    is_international      BOOLEAN DEFAULT FALSE,
    created_at            TIMESTAMP WITHOUT TIME ZONE DEFAULT now(),
    updated_at            TIMESTAMP WITHOUT TIME ZONE DEFAULT now()
);

-- Index opcional para consultas por customer_id e device_id (melhora performance em queries analíticas)
CREATE INDEX IF NOT EXISTS idx_trusted_customer_id ON trusted.transactions_clean (customer_id);
CREATE INDEX IF NOT EXISTS idx_trusted_device_id ON trusted.transactions_clean (device_id);

-- INSERT incremental (apenas insere novos transaction_id; não sobrescreve registros existentes)
INSERT INTO trusted.transactions_clean (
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
    is_international,
    created_at,
    updated_at
)
SELECT
    transaction_id,
    customer_id,
    transaction_datetime,
    amount,
    TRIM(merchant),
    LOWER(TRIM(transaction_type)),
    LOWER(TRIM(channel)),
    device_id,
    ip_address,
    TRIM(city),
    UPPER(TRIM(state)),
    LOWER(TRIM(status)),
    COALESCE(has_chargeback, false),
    COALESCE(is_international, false),
    now() AS created_at,
    now() AS updated_at
FROM raw.transactions
WHERE amount > 0
  AND transaction_datetime IS NOT NULL
  AND customer_id IS NOT NULL
  AND TRIM(customer_id) <> ''
ON CONFLICT (transaction_id) DO NOTHING;