-- Практическая работа № 4
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна
-- Вариант 7. Ассортимент продавцов

-- 1. Основной JOIN: продавцы, товары и позиции заказов

SELECT
    s.seller_id AS seller_id,
    s.seller_city AS seller_city,
    oi.order_id AS order_id,
    oi.product_id AS product_id,
    p.product_category_name AS product_category
FROM olist.sellers AS s
INNER JOIN olist.order_items AS oi
    ON s.seller_id = oi.seller_id
INNER JOIN olist.products AS p
    ON oi.product_id = p.product_id
ORDER BY s.seller_id, oi.product_id;

-- 3. LEFT JOIN: все продавцы, включая продавцов без позиций заказов

SELECT
    s.seller_id AS seller_id,
    s.seller_city AS seller_city,
    oi.order_id AS order_id,
    oi.product_id AS product_id
FROM olist.sellers AS s
LEFT JOIN olist.order_items AS oi
    ON s.seller_id = oi.seller_id
ORDER BY s.seller_id;

-- 4. Антисоединение: продавцы без позиций заказов

SELECT
    s.seller_id AS seller_id,
    s.seller_city AS seller_city,
    s.seller_state AS seller_state
FROM olist.sellers AS s
LEFT JOIN olist.order_items AS oi
    ON s.seller_id = oi.seller_id
WHERE oi.seller_id IS NULL
ORDER BY s.seller_id;

-- 5. Намеренно ошибочный JOIN
-- 5.1. Правильное количество заказов и исходная сумма

SELECT
    COUNT(*) AS original_items_count,
    SUM(oi.price) AS original_items_sum
FROM olist.order_items AS oi;


-- 5. Ошибочный JOIN: размножение позиций из-за нескольких платежей

SELECT
    COUNT(*) AS incorrect_items_count,
    SUM(oi.price) AS incorrect_items_sum
FROM olist.order_items AS oi
JOIN olist.order_payments AS op
    ON oi.order_id = op.order_id;