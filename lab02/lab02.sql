
-- Практическая работа № 2
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна
-- Вариант 7
-- Штат X: CE
-- Штат Y: PE

-- 1. Формирование A и B и подсчёт количества строк
-- A — товары, купленные клиентами из штата CE.
-- B — товары, купленные клиентами из штата PE.
-- Учитываются только доставленные заказы (delivered).

SELECT
    'A (CE)' AS set_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT oi.product_id) AS distinct_products
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'CE'
  AND o.order_status = 'delivered'

UNION ALL

SELECT
    'B (PE)' AS set_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT oi.product_id) AS distinct_products
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'PE'
  AND o.order_status = 'delivered';



-- 2. Объединение множеств A и B.


-- A ∪ B через UNION
SELECT product_id as union_result
FROM (
    SELECT oi.product_id
    FROM olist.order_items oi
    JOIN olist.orders o ON oi.order_id = o.order_id
    JOIN olist.customers c ON o.customer_id = c.customer_id
    WHERE c.customer_state = 'CE'
      AND o.order_status = 'delivered'

    UNION

    SELECT oi.product_id
    FROM olist.order_items oi
    JOIN olist.orders o ON oi.order_id = o.order_id
    JOIN olist.customers c ON o.customer_id = c.customer_id
    WHERE c.customer_state = 'PE'
      AND o.order_status = 'delivered'
) AS union_result;

-- A ∪ B через UNION ALL
SELECT product_id as union_all_result
FROM (
    SELECT oi.product_id
    FROM olist.order_items oi
    JOIN olist.orders o ON oi.order_id = o.order_id
    JOIN olist.customers c ON o.customer_id = c.customer_id
    WHERE c.customer_state = 'CE'
      AND o.order_status = 'delivered'

    UNION ALL

    SELECT oi.product_id
    FROM olist.order_items oi
    JOIN olist.orders o ON oi.order_id = o.order_id
    JOIN olist.customers c ON o.customer_id = c.customer_id
    WHERE c.customer_state = 'PE'
      AND o.order_status = 'delivered'
) AS union_all_result;



-- 3. Пересечение множеств A и B.
-- INTERSECT возвращает product_id, присутствующие в обоих множествах.

SELECT oi.product_id as intersection
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'CE'
  AND o.order_status = 'delivered'

INTERSECT

SELECT oi.product_id as intersection
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'PE'
  AND o.order_status = 'delivered'

ORDER BY intersection;


-- 4. Разность множеств A - B.
-- Товары из CE, которых нет среди покупок PE.

SELECT oi.product_id as "A-B"
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'CE'
  AND o.order_status = 'delivered'

EXCEPT

SELECT oi.product_id as "A-B"
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'PE'
  AND o.order_status = 'delivered';


-- Разность множеств B - A.
-- Товары из PE, которых нет среди покупок CE.

SELECT oi.product_id as "B-A"
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'PE'
  AND o.order_status = 'delivered'

EXCEPT

SELECT oi.product_id as "B-A"
FROM olist.order_items oi
JOIN olist.orders o ON oi.order_id = o.order_id
JOIN olist.customers c ON o.customer_id = c.customer_id
WHERE c.customer_state = 'CE'
  AND o.order_status = 'delivered';


-- 5. Проверка коммутативности объединения и пересечения.
-- Сравниваем результаты операций в обоих порядках.

-- Проверка коммутативности UNION.
SELECT
    'UNION' AS "operation",
    COUNT(*) AS "different_rows"
FROM (
    (
        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'CE'
          AND ord.order_status = 'delivered'

        UNION

        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'PE'
          AND ord.order_status = 'delivered'
    )
    EXCEPT
    (
        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'PE'
          AND ord.order_status = 'delivered'

        UNION

        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'CE'
          AND ord.order_status = 'delivered'
    )
) AS union_difference

UNION ALL

-- Проверка коммутативности INTERSECT.
SELECT
    'INTERSECT' AS "operation",
    COUNT(*) AS "different_rows"
FROM (
    (
        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'CE'
          AND ord.order_status = 'delivered'

        INTERSECT

        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'PE'
          AND ord.order_status = 'delivered'
    )
    EXCEPT
    (
        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'PE'
          AND ord.order_status = 'delivered'

        INTERSECT

        SELECT oi.product_id
        FROM olist.order_items AS oi
        JOIN olist.orders AS ord ON oi.order_id = ord.order_id
        JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
        WHERE cust.customer_state = 'CE'
          AND ord.order_status = 'delivered'
    )
) AS intersect_difference;

-- Различных значений нет, следовательно, объединение и пересечение коммутативны

-- 6. Проверка некоммутативности разности.
-- Сравниваем количество элементов в A - B и B - A.

SELECT
    'A - B' AS "operation",
    COUNT(*) AS "product_count"
FROM (
    SELECT oi.product_id
    FROM olist.order_items AS oi
    JOIN olist.orders AS ord ON oi.order_id = ord.order_id
    JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
    WHERE cust.customer_state = 'CE'
      AND ord.order_status = 'delivered'

    EXCEPT

    SELECT oi.product_id
    FROM olist.order_items AS oi
    JOIN olist.orders AS ord ON oi.order_id = ord.order_id
    JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
    WHERE cust.customer_state = 'PE'
      AND ord.order_status = 'delivered'
) AS difference_ab

UNION ALL

SELECT
    'B - A' AS "operation",
    COUNT(*) AS "product_count"
FROM (
    SELECT oi.product_id
    FROM olist.order_items AS oi
    JOIN olist.orders AS ord ON oi.order_id = ord.order_id
    JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
    WHERE cust.customer_state = 'PE'
      AND ord.order_status = 'delivered'

    EXCEPT

    SELECT oi.product_id
    FROM olist.order_items AS oi
    JOIN olist.orders AS ord ON oi.order_id = ord.order_id
    JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
    WHERE cust.customer_state = 'CE'
      AND ord.order_status = 'delivered'
) AS difference_ba;

-- Значения различны, следовательно, комутативность не выполняется

-- 7. Пересечение A и B с помощью EXISTS без INTERSECT.

SELECT DISTINCT
    oi.product_id AS "A_intersect_B_exists_product_id"
FROM olist.order_items AS oi
JOIN olist.orders AS ord
    ON oi.order_id = ord.order_id
JOIN olist.customers AS cust
    ON ord.customer_id = cust.customer_id
WHERE cust.customer_state = 'CE'
  AND ord.order_status = 'delivered'
  AND EXISTS (
      SELECT 1
      FROM olist.order_items AS oi_b
      JOIN olist.orders AS ord_b
          ON oi_b.order_id = ord_b.order_id
      JOIN olist.customers AS cust_b
          ON ord_b.customer_id = cust_b.customer_id
      WHERE cust_b.customer_state = 'PE'
        AND ord_b.order_status = 'delivered'
        AND oi_b.product_id = oi.product_id
  )
   ORDER BY "A_intersect_B_exists_product_id";


-- 8. Демонстрация дубликатов при использовании UNION ALL вместо UNION.
-- Объединяем A и B, сохраняя повторяющиеся product_id.

-- 8. Демонстрация дубликатов при удалении DISTINCT.
-- Проверяем пересечение A и B через EXISTS без устранения повторов.

SELECT
    oi.product_id AS intersection_with_duplicates
FROM olist.order_items AS oi
JOIN olist.orders AS ord ON oi.order_id = ord.order_id
JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
WHERE cust.customer_state = 'CE'
  AND ord.order_status = 'delivered'
  AND EXISTS (
      SELECT 1
      FROM olist.order_items AS oi_b
      JOIN olist.orders AS ord_b ON oi_b.order_id = ord_b.order_id
      JOIN olist.customers AS cust_b ON ord_b.customer_id = cust_b.customer_id
      WHERE cust_b.customer_state = 'PE'
        AND ord_b.order_status = 'delivered'
        AND oi_b.product_id = oi.product_id
  )
ORDER BY oi.product_id;

-- 8.1. Проверка дубликатов в результате пересечения A и B.
-- Показываем только product_id, которые встречаются более одного раза.

SELECT
    oi.product_id AS repeated_product_id,
    COUNT(*) AS number_of_occurrences
FROM olist.order_items AS oi
JOIN olist.orders AS ord
    ON oi.order_id = ord.order_id
JOIN olist.customers AS cust
    ON ord.customer_id = cust.customer_id
WHERE cust.customer_state = 'CE'
  AND ord.order_status = 'delivered'
  AND EXISTS (
      SELECT 1
      FROM olist.order_items AS oi_b
      JOIN olist.orders AS ord_b
          ON oi_b.order_id = ord_b.order_id
      JOIN olist.customers AS cust_b
          ON ord_b.customer_id = cust_b.customer_id
      WHERE cust_b.customer_state = 'PE'
        AND ord_b.order_status = 'delivered'
        AND oi_b.product_id = oi.product_id
  )
GROUP BY oi.product_id
HAVING COUNT(*) > 1
ORDER BY number_of_occurrences DESC
LIMIT 10;


-- 9. Выводы о множествах и мультимножествах.

-- UNION удаляет повторяющиеся строки и возвращает множество.
-- INTERSECT возвращает только уникальные строки, присутствующие в обоих множествах.
-- EXCEPT возвращает уникальные строки первого множества, отсутствующие во втором.
-- UNION ALL сохраняет все повторения и возвращает мультимножество.
-- INTERSECT ALL сохраняет повторения общих элементов с учетом их кратности.
-- EXCEPT ALL сохраняет разницу кратностей повторяющихся элементов.
-- DISTINCT удаляет дубликаты из результата SELECT.
-- Обычный SELECT без DISTINCT может возвращать повторяющиеся строки.


-- Итоговый подсчёт мощностей множеств A и B.

WITH
-- Множество A: штат CE.
a AS (
    SELECT DISTINCT
        oi.product_id AS product_id
    FROM olist.order_items AS oi
    JOIN olist.orders AS ord ON oi.order_id = ord.order_id
    JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
    WHERE cust.customer_state = 'CE'
      AND ord.order_status = 'delivered'
),

-- Множество B: штат PE.
b AS (
    select DISTINCT
        oi.product_id AS product_id
    FROM olist.order_items AS oi
    JOIN olist.orders AS ord ON oi.order_id = ord.order_id
    JOIN olist.customers AS cust ON ord.customer_id = cust.customer_id
    WHERE cust.customer_state = 'PE'
      AND ord.order_status = 'delivered'
),

-- Объединение A и B.
union_ab AS (
    SELECT product_id FROM a
    UNION
    SELECT product_id FROM b
),

-- Объединение A и B с сохранением дубликатов.
union_all_ab AS (
    SELECT product_id FROM a
    UNION ALL
    SELECT product_id FROM b
),

-- Пересечение A и B.
intersect_ab AS (
    SELECT product_id FROM a
    INTERSECT
    SELECT product_id FROM b
),

-- Разность A - B.
except_ab AS (
    SELECT product_id FROM a
    EXCEPT
    SELECT product_id FROM b
)

-- Подсчёт количества элементов.
SELECT 'A (CE)' AS "set_name", COUNT(*) AS "quantity" FROM a

UNION ALL

SELECT 'B (PE)', COUNT(*) FROM b

UNION ALL

SELECT 'A UNION ALL B', COUNT(*) FROM union_all_ab

UNION all

select 'A UNION B', COUNT(*) FROM union_ab

UNION ALL

SELECT 'A INTERSECT B', COUNT(*) FROM intersect_ab

UNION ALL

SELECT 'A EXCEPT B', COUNT(*) FROM except_ab;
