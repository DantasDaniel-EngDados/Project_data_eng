CREATE SCHEMA IF NOT EXISTS raw;

CREATE TABLE IF NOT EXISTS raw.transactions (
    transaction_id        TEXT PRIMARY KEY,
    customer_id           TEXT NOT NULL,
    transaction_datetime  TIMESTAMP NOT NULL,
    amount                NUMERIC(14,2) NOT NULL,
    merchant              TEXT,
    transaction_type      TEXT,
    channel               TEXT,
    device_id             TEXT,
    ip_address            TEXT,
    city                  TEXT,
    state                 TEXT,
    status                TEXT,
    has_chargeback        BOOLEAN,
    is_international      BOOLEAN
);

CREATE TABLE IF NOT EXISTS raw.transactions_stage (
    transaction_id        TEXT,
    customer_id           TEXT,
    transaction_datetime  TEXT,
    amount                TEXT,
    merchant              TEXT,
    transaction_type      TEXT,
    channel               TEXT,
    device_id             TEXT,
    ip_address            TEXT,
    city                  TEXT,
    state                 TEXT,
    status                TEXT,
    has_chargeback        TEXT,
    is_international      TEXT
);