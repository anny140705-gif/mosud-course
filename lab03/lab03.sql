-- Практическая работа № 3
-- Вариант 7
-- Отношение: sellers
-- Штаты: PR, SC, RS

-- 3. Выборка и проекция.

SELECT
    s.seller_id AS seller_id,
    s.seller_city AS city,
    s.seller_state AS state
FROM olist.sellers AS s
WHERE s.seller_state IN ('PR', 'SC', 'RS')
ORDER BY s.seller_id;



-- 4. Разбиение на две последовательные выборки.

SELECT
    s.seller_id AS seller_id,
    s.seller_city AS city,
    s.seller_state AS state
FROM olist.sellers AS s
WHERE s.seller_state IS NOT NULL
  AND s.seller_state IN ('PR', 'SC', 'RS')
ORDER BY s.seller_id;

-- Проверка эквивалентности результатов.

WITH original_result AS (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state
    FROM olist.sellers AS s
    WHERE s.seller_state IN ('PR', 'SC', 'RS')
),
split_result AS (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state
    FROM olist.sellers AS s
    WHERE s.seller_state IS NOT NULL
      AND s.seller_state IN ('PR', 'SC', 'RS')
)
SELECT 'Original EXCEPT Split' AS comparison, COUNT(*) AS differences
FROM (
    SELECT * FROM original_result
    EXCEPT
    SELECT * FROM split_result
) AS diff_1;


-- 5. Ранняя проекция ненужных столбцов.

SELECT
    projected.seller_id AS seller_id,
    projected.seller_city AS city,
    projected.seller_state AS state
FROM (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state
    FROM olist.sellers AS s
) AS projected
WHERE projected.seller_state IN ('PR', 'SC', 'RS')
ORDER BY projected.seller_id;


-- Пункт 6. Дубликаты в проекции. Сравнение SELECT и SELECT DISTINCT

SELECT
    s.seller_id AS seller_id,
    s.seller_city AS city,
    s.seller_state AS state
FROM olist.sellers AS s
WHERE s.seller_state IN ('PR', 'SC', 'RS');

-- Сравнение количества строк с DISTINCT и без него.

SELECT
    COUNT(*) AS rows_without_distinct,
    COUNT(DISTINCT (s.seller_id, s.seller_city, s.seller_state))
        AS rows_with_distinct
FROM olist.sellers AS s
WHERE s.seller_state IN ('PR', 'SC', 'RS');

-- Дубликатов нет, тк seller_id - уникальный идентификатор продавца