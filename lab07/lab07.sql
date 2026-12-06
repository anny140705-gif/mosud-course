-- Практическая работа № 7
-- NULL, трёхзначная логика и качество данных
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна


-- 1. Подсчёт NULL во всех необязательных столбцах
-- Таблицы: orders, products, order_reviews

WITH nullable_columns AS (
    SELECT
        table_name,
        column_name
    FROM information_schema.columns
    WHERE table_schema = 'olist'
      AND table_name IN ('orders', 'products', 'order_reviews')
      AND is_nullable = 'YES'
),
table_data AS (
    SELECT
        'orders' AS table_name,
        TO_JSONB(o) AS row_data
    FROM olist.orders AS o

    UNION ALL

    SELECT
        'products' AS table_name,
        TO_JSONB(p) AS row_data
    FROM olist.products AS p

    UNION ALL

    SELECT
        'order_reviews' AS table_name,
        TO_JSONB(r) AS row_data
    FROM olist.order_reviews AS r
),
expanded_data AS (
    SELECT
        td.table_name,
        e.key AS column_name,
        e.value AS column_value
    FROM table_data AS td
    CROSS JOIN LATERAL JSONB_EACH(td.row_data) AS e
    INNER JOIN nullable_columns AS nc
        ON nc.table_name = td.table_name
       AND nc.column_name = e.key
)
SELECT
    table_name,
    column_name,
    COUNT(*) FILTER (
        WHERE column_value = 'null'::jsonb
    ) AS null_count
FROM expanded_data
GROUP BY
    table_name,
    column_name
HAVING COUNT(*) FILTER (
    WHERE column_value = 'null'::jsonb
) > 0
ORDER BY
    table_name,
    column_name;
    
    -- 2. Сравнение COUNT(*) и COUNT(order_delivered_customer_date)

SELECT
    COUNT(*) AS total_orders,
    COUNT(order_delivered_customer_date) AS orders_with_delivery_date
FROM olist.orders;

/* COUNT(*) учитывает все строки таблицы, а COUNT(столбец) учитывает только строки, в которых значение указанного столбца не равно NULL. 
Поэтому результаты различаются. */

-- 3. Демонстрация неправильного сравнения с NULL и исправление


SELECT
    'column = NULL' AS comparison,
    COUNT(*) AS result
FROM olist.orders
WHERE order_delivered_customer_date = NULL

UNION ALL

SELECT
    'column IS NULL' AS comparison,
    COUNT(*) AS result
FROM olist.orders
WHERE order_delivered_customer_date IS NULL

UNION ALL

SELECT
    'column IS NOT NULL' AS comparison,
    COUNT(*) AS result
FROM olist.orders
WHERE order_delivered_customer_date IS NOT NULL;


-- 4. Демонстрация IS DISTINCT FROM на данных таблицы order_reviews

SELECT
    r.review_id AS review_id,
    r.review_comment_title AS review_title,
    r.review_comment_message AS review_message,
    r.review_comment_title IS DISTINCT FROM
        r.review_comment_message AS values_are_distinct
FROM olist.order_reviews AS r
LIMIT 20;

-- 5. Сравнение NOT IN и NOT EXISTS

-- 5.1 Создание временной таблицы
DROP TABLE IF EXISTS temp_ids;

CREATE TEMP TABLE temp_ids (
    id TEXT
);

-- Добавление существующего order_id
INSERT INTO temp_ids (id)
SELECT o.order_id
FROM olist.orders AS o
LIMIT 1;

-- Добавление NULL
INSERT INTO temp_ids (id)
VALUES (NULL);

-- 5.2. Сравнение NOT IN и NOT EXISTS

SELECT
    'NOT IN' AS method,
    COUNT(*) AS remaining_orders
FROM olist.orders AS o
WHERE o.order_id NOT IN (
    SELECT t.id
    FROM temp_ids AS t
)

UNION ALL

SELECT
    'NOT EXISTS' AS method,
    COUNT(*) AS remaining_orders
FROM olist.orders AS o
WHERE NOT EXISTS (
    SELECT 1
    FROM temp_ids AS t
    WHERE t.id = o.order_id
);


-- 6. Сравнение фильтрации в ON и WHERE

-- Вариант 1. Условие находится в ON
SELECT
    'Фильтр в ON' AS filter_location,
    COUNT(DISTINCT o.order_id) AS order_count
FROM olist.orders AS o
LEFT JOIN olist.order_reviews AS r
    ON o.order_id = r.order_id
   AND r.review_score >= 4

UNION ALL

-- Вариант 2. Условие находится в WHERE
SELECT
    'Фильтр в WHERE' AS filter_location,
    COUNT(DISTINCT o.order_id) AS order_count
FROM olist.orders AS o
LEFT JOIN olist.order_reviews AS r
    ON o.order_id = r.order_id
WHERE r.review_score >= 4;

/* условие в ON ограничивает строки правой таблицы, участвующие в соединении, но сохраняет все строки левой таблицы. 
Условие в WHERE фильтрует уже полученный результат и фактически превращает LEFT JOIN в INNER JOIN для данного условия.*/


-- 7. Использование COALESCE и NULLIF

-- COALESCE: замена NULL в текстовом поле
SELECT
    r.review_id AS review_id,
    COALESCE(
        r.review_comment_message,
        'Комментарий отсутствует'
    ) AS review_comment
FROM olist.order_reviews AS r
LIMIT 10;

-- NULLIF: безопасное деление
SELECT
    100.0 / NULLIF(0, 0) AS safe_division;


-- 8. Мини-профиль качества данных

SELECT
    'Заказы без фактической даты доставки' AS indicator,
    ROUND(
        COUNT(*) FILTER (
            WHERE order_delivered_customer_date IS NULL
        ) * 100.0 / COUNT(*),
        2
    ) AS missing_percentage
FROM olist.orders

UNION ALL

SELECT
    'Товары без категории',
    ROUND(
        COUNT(*) FILTER (
            WHERE product_category_name IS NULL
        ) * 100.0 / COUNT(*),
        2
    )
FROM olist.products

UNION ALL

SELECT
    'Отзывы без текста',
    ROUND(
        COUNT(*) FILTER (
            WHERE review_comment_message IS NULL
        ) * 100.0 / COUNT(*),
        2
    )
FROM olist.order_reviews;


-- 9. Анализ качества данных

/* Естественный NULL: orders.order_delivered_customer_date.
Дата доставки отсутствует, если заказ ещё не доставлен или был отменён. Это естественное отсутствие значения.

Возможная проблема качества данных: products.product_category_name. Отсутствие категории затрудняет классификацию товара
и анализ продаж по категориям. */