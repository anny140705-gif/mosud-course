-- Практическая работа № 11
-- Представления, CTE и рекурсивные запросы
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна
-- Вариант 7, корневой штат ВА


 -- 1. Создание обычного представления

CREATE OR REPLACE VIEW lab.v_order_summary AS
SELECT
    o.order_id,
    c.customer_state,
    COUNT(oi.order_item_id) AS items_count,
    SUM(oi.price + oi.freight_value) AS order_total
FROM olist.orders o
JOIN olist.customers c
    ON o.customer_id = c.customer_id
JOIN olist.order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    o.order_id,
    c.customer_state;


-- Проверка представления

SELECT *
FROM lab.v_order_summary
ORDER BY order_id
LIMIT 10;


-- 2. Создание материализованного представления

DROP MATERIALIZED VIEW IF EXISTS lab.mv_monthly_state_sales;

CREATE MATERIALIZED VIEW lab.mv_monthly_state_sales AS
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS sales_month,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS orders_count,
    SUM(oi.price + oi.freight_value) AS total_sales
FROM olist.orders o
JOIN olist.customers c
    ON o.customer_id = c.customer_id
JOIN olist.order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE,
    c.customer_state;


-- Проверка материализованного представления

SELECT *
FROM lab.mv_monthly_state_sales
ORDER BY sales_month, customer_state
LIMIT 10;


-- Команда обновления материализованного представления

REFRESH MATERIALIZED VIEW lab.mv_monthly_state_sales;


-- 3. Разбиение на 3 СТЕ

WITH order_data AS (
    -- Первый CTE: данные о заказах и покупателях
    SELECT
        o.order_id,
        c.customer_state
    FROM olist.orders o
    JOIN olist.customers c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),

item_data AS (
    -- Второй CTE: стоимость и количество позиций
    SELECT
        order_id,
        COUNT(*) AS items_count,
        SUM(price + freight_value) AS order_total
    FROM olist.order_items
    GROUP BY order_id
),

state_summary AS (
    -- Третий CTE: объединение заказов с позициями
    SELECT
        od.customer_state,
        COUNT(*) AS orders_count,
        SUM(id.items_count) AS total_items,
        SUM(id.order_total) AS total_sales,
        AVG(id.order_total) AS avg_order_value
    FROM order_data od
    JOIN item_data id
        ON od.order_id = id.order_id
    GROUP BY od.customer_state
)

-- Итоговый результат
SELECT
    customer_state,
    orders_count,
    total_items,
    ROUND(total_sales::NUMERIC, 2) AS total_sales,
    ROUND(avg_order_value::NUMERIC, 2) AS avg_order_value
FROM state_summary
ORDER BY total_sales DESC;

-- 4. Создание таблицы географической иерархии

DROP TABLE IF EXISTS lab.geo_tree;

CREATE TABLE lab.geo_tree (
    node_id TEXT PRIMARY KEY,
    parent_id TEXT REFERENCES lab.geo_tree(node_id),
    node_type TEXT NOT NULL
        CHECK (node_type IN ('country', 'state', 'city')),
    node_name TEXT NOT NULL
);


-- 4.1. Добавление корневого узла — Бразилии

INSERT INTO lab.geo_tree
    (node_id, parent_id, node_type, node_name)
VALUES
    ('BR', NULL, 'country', 'Brazil');


-- 4.2. Добавление штатов

INSERT INTO lab.geo_tree
    (node_id, parent_id, node_type, node_name)
SELECT
    'ST:' || customer_state,
    'BR',
    'state',
    customer_state
FROM olist.customers
GROUP BY customer_state;


-- 4.3. Добавление городов
-- Для каждого штата выбираем до 20 городов
-- с наибольшим количеством клиентов

WITH city_counts AS (
    SELECT
        customer_state,
        customer_city,
        COUNT(*) AS customers_count
    FROM olist.customers
    GROUP BY customer_state, customer_city
),
ranked_cities AS (
    SELECT
        customer_state,
        customer_city,
        customers_count,
        ROW_NUMBER() OVER (
            PARTITION BY customer_state
            ORDER BY customers_count DESC, customer_city
        ) AS rn
    FROM city_counts
)
INSERT INTO lab.geo_tree
    (node_id, parent_id, node_type, node_name)
SELECT
    'CITY:' || customer_state || ':' || customer_city,
    'ST:' || customer_state,
    'city',
    customer_city
FROM ranked_cities
WHERE rn <= 20;


-- 4.4. Проверка созданной иерархии

SELECT
    node_type,
    COUNT(*) AS nodes_count
FROM lab.geo_tree
GROUP BY node_type
ORDER BY node_type;


-- 4.5. Просмотр узлов штата BA и его городов

SELECT *
FROM lab.geo_tree
WHERE node_id = 'ST:BA'
   OR parent_id = 'ST:BA'
ORDER BY node_type, node_name;


-- 5. Рекурсивный вывод поддерева штата BA

WITH RECURSIVE geo_subtree AS (
    -- Начальный узел: штат BA
    SELECT
        node_id,
        parent_id,
        node_type,
        node_name,
        0 AS depth,
        ARRAY[node_id]::TEXT[] AS path
    FROM lab.geo_tree
    WHERE node_id = 'ST:BA'

    UNION ALL

    -- Рекурсивная часть: поиск дочерних узлов
    SELECT
        child.node_id,
        child.parent_id,
        child.node_type,
        child.node_name,
        parent.depth + 1,
        parent.path || child.node_id
    FROM lab.geo_tree child
    JOIN geo_subtree parent
        ON child.parent_id = parent.node_id
)
SELECT
    depth,
    node_id,
    path,
    node_name
FROM geo_subtree
ORDER BY path;



-- 6. Поиск предков города Salvador

WITH RECURSIVE ancestors AS (
    -- Начальный узел: город Salvador
    SELECT
        node_id,
        parent_id,
        node_type,
        node_name,
        0 AS depth,
        ARRAY[node_id]::TEXT[] AS path
    FROM lab.geo_tree
    WHERE node_id = 'CITY:BA:salvador'

    UNION ALL

    -- Рекурсивная часть: поиск родительских узлов
    SELECT
        parent.node_id,
        parent.parent_id,
        parent.node_type,
        parent.node_name,
        child.depth + 1,
        ARRAY[parent.node_id] || child.path
    FROM lab.geo_tree parent
    JOIN ancestors child
        ON parent.node_id = child.parent_id
)
SELECT
    depth,
    node_id,
    path,
    node_name
FROM ancestors
ORDER BY depth DESC;


-- 7. Подсчёт потомков каждого штата

WITH RECURSIVE descendants AS (
    -- Начальные узлы: все штаты
    SELECT
        node_id AS state_id,
        node_id AS current_id,
        0 AS depth
    FROM lab.geo_tree
    WHERE node_type = 'state'

    UNION ALL

    -- Поиск дочерних узлов
    SELECT
        d.state_id,
        child.node_id,
        d.depth + 1
    FROM descendants d
    JOIN lab.geo_tree child
        ON child.parent_id = d.current_id
)
SELECT
    state_id,
    COUNT(*) FILTER (WHERE depth > 0) AS descendants_count
FROM descendants
GROUP BY state_id
ORDER BY state_id;



