-- Cria o schema analytics se ainda não existir (namespace para objetos analíticos).
CREATE SCHEMA IF NOT EXISTS analytics;

-- Cria a tabela analytics.fraud_signals caso não exista.
-- Define transaction_id como PRIMARY KEY para permitir upserts por conflito.
CREATE TABLE IF NOT EXISTS analytics.fraud_signals (
    transaction_id        TEXT PRIMARY KEY,   -- identificador único da transação
    customer_id           TEXT,               -- id do cliente
    transaction_datetime  TIMESTAMP,          -- data/hora da transação
    amount                NUMERIC(14,2),     -- valor da transação
    merchant              TEXT,               -- nome do estabelecimento
    transaction_type      TEXT,               -- tipo (purchase, transfer, in-app etc.)
    channel               TEXT,               -- canal (card, cash, bank_app etc.)
    device_id             TEXT,               -- identificador do dispositivo
    ip_address            TEXT,               -- IP da transação
    city                  TEXT,               -- cidade
    state                 TEXT,               -- estado (UF)
    status                TEXT,               -- status (approved, declined, failed)
    has_chargeback        BOOLEAN,            -- indicador de chargeback
    is_international      BOOLEAN,            -- indicador de internacional
    rule_chargeback       BOOLEAN DEFAULT FALSE, -- sinal: chargeback
    rule_international    BOOLEAN DEFAULT FALSE, -- sinal: transação internacional
    rule_high_amount      BOOLEAN DEFAULT FALSE, -- sinal: valor alto
    rule_shared_device    BOOLEAN DEFAULT FALSE, -- sinal: device compartilhado por vários clientes
    rule_velocity_5min    BOOLEAN DEFAULT FALSE, -- sinal: muitas transações em 5 minutos
    risk_score            INTEGER DEFAULT 0,  -- pontuação de risco agregada
    risk_level            TEXT,              -- nível qualitativo: low/medium/high
    created_at            TIMESTAMP DEFAULT now(),  -- quando foi inserido pela primeira vez
    updated_at            TIMESTAMP DEFAULT now()   -- quando foi atualizado pela última vez
);

-- CTE: shared_devices identifica device_id usados por mais de um cliente (sinal de risco).
WITH shared_devices AS (
    SELECT device_id
    FROM trusted.transactions_clean
    WHERE device_id IS NOT NULL
      AND TRIM(device_id) <> ''             -- ignora device_id vazios
    GROUP BY device_id
    HAVING COUNT(DISTINCT customer_id) > 1  -- pega devices com mais de 1 cliente distinto
),

-- CTE: velocity_check identifica transações que pertencem a clientes com >= 3 transações
-- na janela de 5 minutos (velocidade). Aqui marcamos as transaction_id que atendem esse critério.
velocity_check AS (
    SELECT
        t1.transaction_id
    FROM trusted.transactions_clean t1
    JOIN trusted.transactions_clean t2
      ON t1.customer_id = t2.customer_id
     AND t2.transaction_datetime BETWEEN t1.transaction_datetime - INTERVAL '5 minutes'
                                     AND t1.transaction_datetime
    GROUP BY t1.transaction_id
    HAVING COUNT(t2.transaction_id) >= 3     -- 3 ou mais transações na janela de 5 minutos
)

-- Inserção/upsert na tabela de sinais de fraude.
-- Para cada registro em trusted.transactions_clean, calcula sinais e insere/atualiza analytics.fraud_signals.
INSERT INTO analytics.fraud_signals (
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
    rule_chargeback,
    rule_international,
    rule_high_amount,
    rule_shared_device,
    rule_velocity_5min,
    risk_score,
    risk_level,
    created_at,
    updated_at
)
SELECT
    t.transaction_id,
    t.customer_id,
    t.transaction_datetime,
    t.amount,
    t.merchant,
    t.transaction_type,
    t.channel,
    t.device_id,
    t.ip_address,
    t.city,
    t.state,
    t.status,
    t.has_chargeback,
    t.is_international,

    -- regra: chargeback verdadeiro -> sinal true
    COALESCE(t.has_chargeback, false) AS rule_chargeback,

    -- regra: transação internacional -> sinal true
    COALESCE(t.is_international, false) AS rule_international,

    -- regra: valor alto (ex.: >= 3000) -> sinal true
    CASE WHEN t.amount >= 3000 THEN true ELSE false END AS rule_high_amount,

    -- regra: device compartilhado identificado na CTE shared_devices
    CASE WHEN sd.device_id IS NOT NULL THEN true ELSE false END AS rule_shared_device,

    -- regra: velocity; se transaction_id está na CTE velocity_check então true
    CASE WHEN vc.transaction_id IS NOT NULL THEN true ELSE false END AS rule_velocity_5min,

    -- soma de pontos para formar um score (exemplo ponderado simples)
    (
        CASE WHEN COALESCE(t.has_chargeback, false) THEN 50 ELSE 0 END +
        CASE WHEN COALESCE(t.is_international, false) THEN 20 ELSE 0 END +
        CASE WHEN t.amount >= 3000 THEN 15 ELSE 0 END +
        CASE WHEN sd.device_id IS NOT NULL THEN 10 ELSE 0 END +
        CASE WHEN vc.transaction_id IS NOT NULL THEN 5 ELSE 0 END
    ) AS risk_score,

    -- converte o score num nível qualitativo (high/medium/low)
    CASE
        WHEN (
            CASE WHEN COALESCE(t.has_chargeback, false) THEN 50 ELSE 0 END +
            CASE WHEN COALESCE(t.is_international, false) THEN 20 ELSE 0 END +
            CASE WHEN t.amount >= 3000 THEN 15 ELSE 0 END +
            CASE WHEN sd.device_id IS NOT NULL THEN 10 ELSE 0 END +
            CASE WHEN vc.transaction_id IS NOT NULL THEN 5 ELSE 0 END
        ) >= 50 THEN 'high'   -- score >= 50 -> alto risco
        WHEN (
            CASE WHEN COALESCE(t.has_chargeback, false) THEN 50 ELSE 0 END +
            CASE WHEN COALESCE(t.is_international, false) THEN 20 ELSE 0 END +
            CASE WHEN t.amount >= 3000 THEN 15 ELSE 0 END +
            CASE WHEN sd.device_id IS NOT NULL THEN 10 ELSE 0 END +
            CASE WHEN vc.transaction_id IS NOT NULL THEN 5 ELSE 0 END
        ) >= 20 THEN 'medium' -- 20 <= score < 50 -> médio
        ELSE 'low'             -- score < 20 -> baixo
    END AS risk_level,

    now(), -- created_at (para novos registros)
    now()  -- updated_at
FROM trusted.transactions_clean t
LEFT JOIN shared_devices sd
       ON t.device_id = sd.device_id   -- junta para marcar device compartilhado
LEFT JOIN velocity_check vc
       ON t.transaction_id = vc.transaction_id -- junta para marcar velocity

-- Se já existir um registro com o mesmo transaction_id, atualiza os campos com os valores recém-calculados.
ON CONFLICT (transaction_id) DO UPDATE
SET
    customer_id = EXCLUDED.customer_id,
    transaction_datetime = EXCLUDED.transaction_datetime,
    amount = EXCLUDED.amount,
    merchant = EXCLUDED.merchant,
    transaction_type = EXCLUDED.transaction_type,
    channel = EXCLUDED.channel,
    device_id = EXCLUDED.device_id,
    ip_address = EXCLUDED.ip_address,
    city = EXCLUDED.city,
    state = EXCLUDED.state,
    status = EXCLUDED.status,
    has_chargeback = EXCLUDED.has_chargeback,
    is_international = EXCLUDED.is_international,
    rule_chargeback = EXCLUDED.rule_chargeback,
    rule_international = EXCLUDED.rule_international,
    rule_high_amount = EXCLUDED.rule_high_amount,
    rule_shared_device = EXCLUDED.rule_shared_device,
    rule_velocity_5min = EXCLUDED.rule_velocity_5min,
    risk_score = EXCLUDED.risk_score,
    risk_level = EXCLUDED.risk_level,
    updated_at = now();  -- atualiza o timestamp de modificação