-- Практическая работа № 5
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна
-- Вариант 7
-- Целевые штаты: MA, PI, CE


-- 1. Создание СТЕ из трех значений варианта

WITH target_states AS (
    SELECT state_code
    FROM (VALUES
        ('MA'),
        ('PI'),
        ('CE')
    ) AS v(state_code)
)
SELECT
    ts.state_code AS target_state
FROM target_states AS ts
ORDER BY ts.state_code;

-- 2. Реляционное деление через двойной NOT EXISTS

WITH target_states AS (
    SELECT state_code
    FROM (VALUES
        ('MA'),
        ('PI'),
        ('CE')
    ) AS v(state_code)
),
category_states AS (
    SELECT DISTINCT
        p.product_category_name AS category_name,
        c.customer_state AS customer_state
    FROM olist.orders AS o
    INNER JOIN olist.customers AS c
        ON o.customer_id = c.customer_id
    INNER JOIN olist.order_items AS oi
        ON o.order_id = oi.order_id
    INNER JOIN olist.products AS p
        ON oi.product_id = p.product_id
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
)
SELECT
    cs.category_name AS product_category
FROM (
    SELECT DISTINCT
        category_name
    FROM category_states
) AS cs
WHERE NOT EXISTS (
    SELECT 1
    FROM target_states AS ts
    WHERE NOT EXISTS (
        SELECT 1
        FROM category_states AS cs2
        WHERE cs2.category_name = cs.category_name
          AND cs2.customer_state = ts.state_code
    )
)
ORDER BY cs.category_name;


-- 3. Реляционное деление через GROUP BY и HAVING

WITH target_states AS (
    SELECT state_code
    FROM (VALUES
        ('MA'),
        ('PI'),
        ('CE')
    ) AS v(state_code)
),
category_states AS (
    SELECT DISTINCT
        p.product_category_name AS category_name,
        c.customer_state AS customer_state
    FROM olist.orders AS o
    INNER JOIN olist.customers AS c
        ON o.customer_id = c.customer_id
    INNER JOIN olist.order_items AS oi
        ON o.order_id = oi.order_id
    INNER JOIN olist.products AS p
        ON oi.product_id = p.product_id
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
)
SELECT
    cs.category_name AS product_category
FROM category_states AS cs
INNER JOIN target_states AS ts
    ON cs.customer_state = ts.state_code
GROUP BY cs.category_name
HAVING COUNT(DISTINCT cs.customer_state) = (
    SELECT COUNT(*)
    FROM target_states
)
ORDER BY cs.category_name;

-- 4. Реляционное деление через EXCEPT и NOT EXISTS

WITH target_states AS (
    SELECT state_code
    FROM (VALUES
        ('MA'),
        ('PI'),
        ('CE')
    ) AS v(state_code)
),
category_states AS (
    SELECT DISTINCT
        p.product_category_name AS category_name,
        c.customer_state AS customer_state
    FROM olist.orders AS o
    INNER JOIN olist.customers AS c
        ON o.customer_id = c.customer_id
    INNER JOIN olist.order_items AS oi
        ON o.order_id = oi.order_id
    INNER JOIN olist.products AS p
        ON oi.product_id = p.product_id
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
)
SELECT DISTINCT
    cs.category_name AS product_category
FROM category_states AS cs
WHERE NOT EXISTS (
    SELECT ts.state_code
    FROM target_states AS ts

    EXCEPT

    SELECT cs2.customer_state
    FROM category_states AS cs2
    WHERE cs2.category_name = cs.category_name
)
ORDER BY product_category;


-- 5. Проверка эквивалентности трёх реализаций

WITH target_states AS (
    SELECT state_code
    FROM (VALUES ('MA'), ('PI'), ('CE')) AS v(state_code)
),
category_states AS (
    SELECT DISTINCT
        p.product_category_name AS category_name,
        c.customer_state
    FROM olist.orders AS o
    JOIN olist.customers AS c ON o.customer_id = c.customer_id
    JOIN olist.order_items AS oi ON o.order_id = oi.order_id
    JOIN olist.products AS p ON oi.product_id = p.product_id
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
),
double_not_exists AS (
    SELECT DISTINCT cs.category_name
    FROM category_states AS cs
    WHERE NOT EXISTS (
        SELECT 1
        FROM target_states AS ts
        WHERE NOT EXISTS (
            SELECT 1
            FROM category_states AS cs2
            WHERE cs2.category_name = cs.category_name
              AND cs2.customer_state = ts.state_code
        )
    )
),
group_having AS (
    SELECT cs.category_name
    FROM category_states AS cs
    JOIN target_states AS ts
        ON cs.customer_state = ts.state_code
    GROUP BY cs.category_name
    HAVING COUNT(DISTINCT cs.customer_state) = (SELECT COUNT(*) FROM target_states)
),
except_method AS (
    SELECT DISTINCT cs.category_name
    FROM category_states AS cs
    WHERE NOT EXISTS (
        SELECT state_code FROM target_states
        EXCEPT
        SELECT customer_state
        FROM category_states AS cs2
        WHERE cs2.category_name = cs.category_name
    )
)
SELECT 'NOT EXISTS / GROUP BY' AS comparison, COUNT(*) AS differences
FROM (
    (SELECT * FROM double_not_exists EXCEPT SELECT * FROM group_having)
    UNION ALL
    (SELECT * FROM group_having EXCEPT SELECT * FROM double_not_exists)
) AS diff

UNION ALL

SELECT 'NOT EXISTS / EXCEPT', COUNT(*)
FROM (
    (SELECT * FROM double_not_exists EXCEPT SELECT * FROM except_method)
    UNION ALL
    (SELECT * FROM except_method EXCEPT SELECT * FROM double_not_exists)
) AS diff;

-- 6. Диагностика категории audio по штатам

SELECT
    p.product_category_name AS product_category,
    c.customer_state AS customer_state,
    COUNT(DISTINCT o.order_id) AS orders_count
FROM olist.orders AS o
JOIN olist.customers AS c
    ON o.customer_id = c.customer_id
JOIN olist.order_items AS oi
    ON o.order_id = oi.order_id
JOIN olist.products AS p
    ON oi.product_id = p.product_id
WHERE o.order_status = 'delivered'
  AND p.product_category_name = 'audio'
  AND c.customer_state IN ('MA', 'PI', 'CE')
GROUP BY
    p.product_category_name,
    c.customer_state
ORDER BY c.customer_state;

-- 7. Проверка при пустом множестве target_states

WITH target_states AS (
    SELECT state_code
    FROM (VALUES
        ('MA'),
        ('PI'),
        ('CE')
    ) AS v(state_code)
    WHERE FALSE
),
category_states AS (
    SELECT DISTINCT
        p.product_category_name AS category_name,
        c.customer_state
    FROM olist.orders AS o
    JOIN olist.customers AS c
        ON o.customer_id = c.customer_id
    JOIN olist.order_items AS oi
        ON o.order_id = oi.order_id
    JOIN olist.products AS p
        ON oi.product_id = p.product_id
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
)
SELECT DISTINCT
    cs.category_name AS product_category
FROM category_states AS cs
WHERE NOT EXISTS (
    SELECT 1
    FROM target_states AS ts
    WHERE NOT EXISTS (
        SELECT 1
        FROM category_states AS cs2
        WHERE cs2.category_name = cs.category_name
          AND cs2.customer_state = ts.state_code
    )
)
ORDER BY cs.category_name;


-- 8. Продавцы, работавшие с покупателями из всех трёх штатов

WITH target_states AS (
    SELECT state_code
    FROM (VALUES
        ('MA'),
        ('PI'),
        ('CE')
    ) AS v(state_code)
),
seller_states AS (
    SELECT DISTINCT
        oi.seller_id,
        c.customer_state
    FROM olist.orders AS o
    JOIN olist.customers AS c
        ON o.customer_id = c.customer_id
    JOIN olist.order_items AS oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    ss.seller_id AS seller_id
FROM seller_states AS ss
JOIN target_states AS ts
    ON ss.customer_state = ts.state_code
GROUP BY ss.seller_id
HAVING COUNT(DISTINCT ss.customer_state) = (
    SELECT COUNT(*)
    FROM target_states
)
ORDER BY ss.seller_id;