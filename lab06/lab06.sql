-- Практическая работа № 6
-- Группа: ИНБО-20-23
-- ФИО: Чеботарёва Анна Кирилловна
-- Вариант 7
-- Отзывы, время ответа на которые больше среднего времени ответа для того же review_score

-- 2. Основное решение: скалярный подзапрос и EXISTS

select DISTINCT
    r.review_id AS review_id
FROM olist.order_reviews AS r
WHERE r.review_answer_timestamp IS NOT NULL
  AND r.review_creation_date IS NOT NULL

  -- Скалярный подзапрос: среднее время ответа
  -- для той же оценки отзыва
  AND EXTRACT(EPOCH FROM (
      r.review_answer_timestamp - r.review_creation_date
  )) / 3600 > (
      SELECT AVG(EXTRACT(EPOCH FROM (
          r2.review_answer_timestamp - r2.review_creation_date
      )) / 3600)
      FROM olist.order_reviews AS r2
      WHERE r2.review_score = r.review_score
        AND r2.review_answer_timestamp IS NOT NULL
        AND r2.review_creation_date IS NOT NULL
  )

  -- Отдельный коррелированный EXISTS
  AND EXISTS (
      SELECT 1
      FROM olist.order_reviews AS r3
      WHERE r3.review_score = r.review_score
        AND r3.review_id <> r.review_id
        AND r3.review_answer_timestamp IS NOT NULL
        AND r3.review_creation_date IS NOT NULL
  )
ORDER BY r.review_id;


-- 3. Альтернативная реализация через JOIN и предварительную агрегацию

WITH average_by_score AS (
    SELECT
        r.review_score,
        AVG(EXTRACT(EPOCH FROM (
            r.review_answer_timestamp - r.review_creation_date
        )) / 3600) AS avg_response_hours
    FROM olist.order_reviews AS r
    WHERE r.review_answer_timestamp IS NOT NULL
      AND r.review_creation_date IS NOT NULL
    GROUP BY r.review_score
)
select DISTINCT
    r.review_id AS review_id
FROM olist.order_reviews AS r
INNER JOIN average_by_score AS ab
    ON r.review_score = ab.review_score
WHERE r.review_answer_timestamp IS NOT NULL
  AND r.review_creation_date IS NOT NULL
  AND EXTRACT(EPOCH FROM (
      r.review_answer_timestamp - r.review_creation_date
  )) / 3600 > ab.avg_response_hours
ORDER BY r.review_id;

-- 4. Проверка эквивалентности через EXCEPT в обе стороны

WITH average_by_score AS (
    SELECT
        r.review_score,
        AVG(
            EXTRACT(EPOCH FROM (
                r.review_answer_timestamp - r.review_creation_date
            )) / 3600
        ) AS avg_response_hours
    FROM olist.order_reviews AS r
    WHERE r.review_answer_timestamp IS NOT NULL
      AND r.review_creation_date IS NOT NULL
    GROUP BY r.review_score
),
main_result AS (
    -- Основное решение: коррелированный скалярный подзапрос
    SELECT
        r.review_id
    FROM olist.order_reviews AS r
    WHERE r.review_answer_timestamp IS NOT NULL
      AND r.review_creation_date IS NOT NULL
      AND EXTRACT(EPOCH FROM (
          r.review_answer_timestamp - r.review_creation_date
      )) / 3600 > (
          SELECT ab.avg_response_hours
          FROM average_by_score AS ab
          WHERE ab.review_score = r.review_score
      )
),
alternative_result AS (
    -- Альтернативное решение: JOIN с предварительной агрегацией
    SELECT
        r.review_id
    FROM olist.order_reviews AS r
    INNER JOIN average_by_score AS ab
        ON r.review_score = ab.review_score
    WHERE r.review_answer_timestamp IS NOT NULL
      AND r.review_creation_date IS NOT NULL
      AND EXTRACT(EPOCH FROM (
          r.review_answer_timestamp - r.review_creation_date
      )) / 3600 > ab.avg_response_hours
)
SELECT
    'Основной EXCEPT альтернативный' AS comparison,
    COUNT(*) AS differences
FROM (
    SELECT review_id FROM main_result
    EXCEPT
    SELECT review_id FROM alternative_result
) AS d1

UNION ALL

SELECT
    'Альтернативный EXCEPT основной' AS comparison,
    COUNT(*) AS differences
FROM (
    SELECT review_id FROM alternative_result
    EXCEPT
    SELECT review_id FROM main_result
) AS d2;


-- 5. Демонстрация использования ANY
-- Отзывы, время ответа на которые больше хотя бы одного
-- среднего времени ответа по оценкам

select DISTINCT
    r.review_id AS review_id
FROM olist.order_reviews AS r
WHERE r.review_answer_timestamp IS NOT NULL
  AND r.review_creation_date IS NOT NULL
  AND EXTRACT(EPOCH FROM (
      r.review_answer_timestamp - r.review_creation_date
  )) / 3600 > ANY (
      SELECT
          AVG(EXTRACT(EPOCH FROM (
              r2.review_answer_timestamp - r2.review_creation_date
          )) / 3600)
      FROM olist.order_reviews AS r2
      WHERE r2.review_answer_timestamp IS NOT NULL
        AND r2.review_creation_date IS NOT NULL
      GROUP BY r2.review_score
  )
ORDER BY r.review_id;
