-- Практическая работа № 8
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна
-- Вариант 7. Договоры продавцов

DROP TABLE IF EXISTS lab.contract_history;
DROP TABLE IF EXISTS lab.commission_rates;
DROP TABLE IF EXISTS lab.seller_contracts;

-- 1. Создание трех новых таблиц

-- 1.1. Создание таблицы договоров продавцов
CREATE TABLE lab.seller_contracts (
    contract_id INTEGER GENERATED ALWAYS AS IDENTITY,
    seller_id VARCHAR NOT NULL,
    contract_number VARCHAR NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE,
    contract_status VARCHAR NOT NULL,

    CONSTRAINT pk_seller_contracts
        PRIMARY KEY (contract_id),

    CONSTRAINT fk_seller_contracts_sellers
        FOREIGN KEY (seller_id)
        REFERENCES olist.sellers (seller_id),

    CONSTRAINT uq_seller_contracts_number
        UNIQUE (contract_number),

    CONSTRAINT uq_seller_contracts_id_seller
        UNIQUE (contract_id, seller_id),

    CONSTRAINT ck_seller_contracts_dates
        CHECK (valid_to IS NULL OR valid_to >= valid_from),

    CONSTRAINT ck_seller_contracts_status
        CHECK (contract_status IN (
            'active', 'suspended', 'expired', 'terminated'
        ))
);


-- 1.2. Создание таблицы комиссионных ставок
CREATE TABLE lab.commission_rates (
    rate_id INTEGER GENERATED ALWAYS AS IDENTITY,
    contract_id INTEGER NOT NULL,
    seller_id VARCHAR NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE,
    commission_percent NUMERIC(5,2) NOT NULL,

    CONSTRAINT pk_commission_rates
        PRIMARY KEY (rate_id),

    CONSTRAINT fk_commission_rates_sellers
        FOREIGN KEY (seller_id)
        REFERENCES olist.sellers (seller_id),

    CONSTRAINT fk_commission_rates_contracts
        FOREIGN KEY (contract_id, seller_id)
        REFERENCES lab.seller_contracts (contract_id, seller_id),

    CONSTRAINT ck_commission_rates_dates
        CHECK (valid_to IS NULL OR valid_to >= valid_from),

    CONSTRAINT ck_commission_rates_percent
        CHECK (commission_percent > 0 AND commission_percent <= 100)
);


-- 1.3. Создание таблицы истории договоров
CREATE TABLE lab.contract_history (
    history_id INTEGER GENERATED ALWAYS AS IDENTITY,
    contract_id INTEGER NOT NULL,
    changed_at TIMESTAMP NOT NULL,
    change_type VARCHAR NOT NULL,
    change_description TEXT,

    CONSTRAINT pk_contract_history
        PRIMARY KEY (history_id),

    CONSTRAINT fk_contract_history_contracts
        FOREIGN KEY (contract_id)
        REFERENCES lab.seller_contracts (contract_id),

    CONSTRAINT ck_contract_history_type
        CHECK (change_type IN (
            'created', 'renewed', 'amended', 'suspended', 'terminated'
        ))
);


-- 1.4. Заполнение таблицы договоров продавцов
INSERT INTO lab.seller_contracts (
    seller_id,
    contract_number,
    valid_from,
    valid_to,
    contract_status
)
SELECT
    s.seller_id,
    'CONTRACT-' || ROW_NUMBER() OVER (ORDER BY s.seller_id),
    DATE '2024-01-01',
    NULL,
    'active'
FROM (
    SELECT seller_id
    FROM olist.sellers
    ORDER BY seller_id
    LIMIT 5
) AS s;


-- 1.5. Заполнение таблицы комиссионных ставок
INSERT INTO lab.commission_rates (
    contract_id,
    seller_id,
    valid_from,
    valid_to,
    commission_percent
)
SELECT
    sc.contract_id,
    sc.seller_id,
    sc.valid_from,
    sc.valid_to,
    10.00
FROM lab.seller_contracts AS sc;


-- 1.6. Заполнение таблицы истории договоров
INSERT INTO lab.contract_history (
    contract_id,
    changed_at,
    change_type,
    change_description
)
SELECT
    sc.contract_id,
    v.changed_at,
    v.change_type,
    v.change_description
FROM lab.seller_contracts AS sc
CROSS JOIN (
    VALUES
        (
            TIMESTAMP '2024-01-01 10:00:00',
            'created',
            'Создание договора с продавцом'
        ),
        (
            TIMESTAMP '2024-06-01 10:00:00',
            'amended',
            'Изменение условий договора'
        )
) AS v(changed_at, change_type, change_description);


-- 1.7. Вывод таблицы договоров продавцов
SELECT *
FROM lab.seller_contracts
ORDER BY contract_id;


-- 1.8. Вывод таблицы комиссионных ставок
SELECT *
FROM lab.commission_rates
ORDER BY rate_id;


-- 1.9. Вывод таблицы истории договоров
SELECT *
FROM lab.contract_history
ORDER BY contract_id, changed_at;




-- 2. Примеры ошибочных операций и объяснение нарушаемых ограничений

-- Ошибка 1. Повторный номер договора.
-- Причина: значение 'CONTRACT-1' уже существует в seller_contracts.
-- Ограничение UNIQUE uq_seller_contracts_number запрещает
-- повторение номера договора.
-- PostgreSQL отклонит INSERT из-за нарушения уникальности.

-- INSERT INTO lab.seller_contracts
-- (seller_id, contract_number, valid_from, contract_status)
-- VALUES (
--     (SELECT seller_id FROM olist.sellers LIMIT 1),
--     'CONTRACT-1',
--     '2024-01-01',
--     'active'
-- );


-- Ошибка 2. Недопустимый процент комиссии — 150%.
-- Причина: допустимый процент должен быть больше 0 и не превышать 100.
-- Ограничение CHECK ck_commission_rates_percent
-- проверяет условие commission_percent > 0 AND commission_percent <= 100.
-- PostgreSQL отклонит INSERT, поскольку 150% не соответствует условию.

-- INSERT INTO lab.commission_rates
-- (contract_id, seller_id, valid_from, commission_percent)
-- SELECT contract_id, seller_id, '2024-01-01', 150.00
-- FROM lab.seller_contracts
-- LIMIT 1;


-- Ошибка 3. Дата окончания договора раньше даты начала.
-- Причина: valid_to не может быть меньше valid_from.
-- Ограничение CHECK ck_seller_contracts_dates
-- проверяет условие valid_to IS NULL OR valid_to >= valid_from.
-- PostgreSQL отклонит UPDATE, поскольку дата окончания
-- 01.01.2023 раньше даты начала договора 01.01.2024.

-- UPDATE lab.seller_contracts
-- SET valid_to = DATE '2023-01-01'
-- WHERE contract_id = 1;



-- 3. Проверка структуры таблиц через information_schema

SELECT
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type,
    CASE
        WHEN tc.constraint_type = 'CHECK' THEN (
            SELECT cc.check_clause
            FROM information_schema.check_constraints cc
            WHERE cc.constraint_name = tc.constraint_name
              AND cc.constraint_schema = tc.constraint_schema
        )
        WHEN tc.constraint_type IN ('PRIMARY KEY', 'UNIQUE') THEN (
            SELECT STRING_AGG(
                kcu.column_name, ', '
                ORDER BY kcu.ordinal_position
            )
            FROM information_schema.key_column_usage kcu
            WHERE kcu.constraint_name = tc.constraint_name
              AND kcu.constraint_schema = tc.constraint_schema
              AND kcu.table_name = tc.table_name
        )
        WHEN tc.constraint_type = 'FOREIGN KEY' THEN (
            SELECT STRING_AGG(
                kcu.column_name || ' -> ' ||
                ccu.table_name || '.' || ccu.column_name,
                ', '
                ORDER BY kcu.ordinal_position
            )
            FROM information_schema.key_column_usage kcu
            JOIN information_schema.constraint_column_usage ccu
              ON ccu.constraint_name = kcu.constraint_name
             AND ccu.constraint_schema = kcu.constraint_schema
            WHERE kcu.constraint_name = tc.constraint_name
              AND kcu.constraint_schema = tc.constraint_schema
              AND kcu.table_name = tc.table_name
        )
    END AS constraint_details
FROM information_schema.table_constraints tc
WHERE tc.constraint_schema = 'lab'
  AND tc.table_name IN (
      'seller_contracts',
      'commission_rates',
      'contract_history'
  )
  AND tc.constraint_type IN (
      'PRIMARY KEY',
      'FOREIGN KEY',
      'UNIQUE',
      'CHECK'
  )

UNION ALL

SELECT
    c.table_name,
    c.column_name,
    'NOT NULL',
    'is_nullable = NO'
FROM information_schema.columns c
WHERE c.table_schema = 'lab'
  AND c.table_name IN (
      'seller_contracts',
      'commission_rates',
      'contract_history'
  )
  AND c.is_nullable = 'NO'

ORDER BY table_name, constraint_type, constraint_name;




