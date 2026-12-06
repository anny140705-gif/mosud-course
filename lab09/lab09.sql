-- Практическая работа № 9
-- Вариант 7. Договоры продавцов
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна

-- Удаление таблиц при повторном запуске скрипта
DROP TABLE IF EXISTS lab.nf_7_contracts;
DROP TABLE IF EXISTS lab.nf_7_rates;
DROP TABLE IF EXISTS lab.nf_7_sellers;


-- 7. Реализация итоговых отношений

-- 7.1. Таблица продавцов
CREATE TABLE lab.nf_7_sellers (
    seller_id VARCHAR PRIMARY KEY,
    seller_city VARCHAR NOT NULL
);

-- 7.2. Таблица комиссионных ставок
CREATE TABLE lab.nf_7_rates (
    rate_code VARCHAR PRIMARY KEY,
    rate_name VARCHAR NOT NULL,
    commission_pct NUMERIC(5,2) NOT NULL,
    CONSTRAINT ck_nf_7_rates_commission
        CHECK (commission_pct > 0 AND commission_pct <= 100)
);

-- 7.3. Таблица договоров
CREATE TABLE lab.nf_7_contracts (
    contract_id INTEGER PRIMARY KEY,
    seller_id VARCHAR NOT NULL,
    rate_code VARCHAR NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    CONSTRAINT fk_nf_7_contracts_sellers
        FOREIGN KEY (seller_id)
        REFERENCES lab.nf_7_sellers (seller_id),
    CONSTRAINT fk_nf_7_contracts_rates
        FOREIGN KEY (rate_code)
        REFERENCES lab.nf_7_rates (rate_code),
    CONSTRAINT ck_nf_7_contracts_dates
        CHECK (end_date IS NULL OR end_date >= start_date)
);

-- 7.4. Проверка создания таблиц
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'lab'
  AND table_name IN (
      'nf_7_sellers',
      'nf_7_rates',
      'nf_7_contracts'
  )
ORDER BY table_name;



-- 8. Заполнение таблиц тестовыми данными

-- 8.1. Очистка таблиц

DELETE FROM lab.nf_7_contracts;
DELETE FROM lab.nf_7_rates;
DELETE FROM lab.nf_7_sellers;


-- 8.2. Заполнение таблицы продавцов
-- Используются реальные идентификаторы из Olist

INSERT INTO lab.nf_7_sellers (seller_id, seller_city)
SELECT seller_id, seller_city
FROM olist.sellers
WHERE seller_city IS NOT NULL
ORDER BY seller_id
LIMIT 3;


-- 8.3. Заполнение таблицы комиссионных ставок

INSERT INTO lab.nf_7_rates
    (rate_code, rate_name, commission_pct)
VALUES
    ('R01', 'Базовая', 5.00),
    ('R02', 'Стандартная', 10.00),
    ('R03', 'Повышенная', 15.00);


-- 8.4. Заполнение таблицы договоров

WITH numbered_sellers AS (
    SELECT
        seller_id,
        ROW_NUMBER() OVER (ORDER BY seller_id) AS rn
    FROM lab.nf_7_sellers
),
test_contracts AS (
    SELECT *
    FROM (VALUES
        (1, 1, 'R01', DATE '2025-01-01', DATE '2025-12-31'),
        (2, 1, 'R01', DATE '2025-02-01', DATE '2026-01-31'),
        (3, 1, 'R01', DATE '2025-03-01', DATE '2026-02-28'),
        (4, 2, 'R02', DATE '2025-04-01', DATE '2026-03-31'),
        (5, 3, 'R02', DATE '2025-05-01', DATE '2026-04-30')
    ) AS t(contract_id, seller_number, rate_code, start_date, end_date)
)
INSERT INTO lab.nf_7_contracts
    (contract_id, seller_id, rate_code, start_date, end_date)
SELECT
    t.contract_id,
    s.seller_id,
    t.rate_code,
    t.start_date,
    t.end_date
FROM test_contracts t
JOIN numbered_sellers s
    ON s.rn = t.seller_number;


-- 8.5. Просмотр таблицы продавцов

SELECT *
FROM lab.nf_7_sellers
ORDER BY seller_id;


-- 8.6. Просмотр таблицы комиссионных ставок

SELECT *
FROM lab.nf_7_rates
ORDER BY rate_code;


-- 8.7. Просмотр таблицы договоров

SELECT *
FROM lab.nf_7_contracts
ORDER BY contract_id;


-- 8.8. Проверка повторного использования идентификаторов

SELECT
    'Продавцы' AS reference_type,
    seller_id AS reference_code,
    COUNT(*) AS contracts_count
FROM lab.nf_7_contracts
GROUP BY seller_id
HAVING COUNT(*) > 1

UNION ALL

SELECT
    'Комиссионные ставки',
    rate_code,
    COUNT(*)
FROM lab.nf_7_contracts
GROUP BY rate_code
HAVING COUNT(*) > 1;


-- 8.9. Проверка связей между таблицами

SELECT
    c.contract_id,
    c.seller_id,
    s.seller_city,
    c.rate_code,
    r.rate_name,
    r.commission_pct,
    c.start_date,
    c.end_date
FROM lab.nf_7_contracts c
JOIN lab.nf_7_sellers s
    ON c.seller_id = s.seller_id
JOIN lab.nf_7_rates r
    ON c.rate_code = r.rate_code
ORDER BY c.contract_id;

