/* =====================================================================
   Лабораторна робота №2
   Представлення (VIEW) та вкладені підзапити
   Варіант 11 — ІС «Ресторан»
   Виконується після lab1.sql
   ===================================================================== */

USE restaurant_variant11;


/* ---------------------------------------------------------------------
   1. ПРЕДСТАВЛЕННЯ (CREATE VIEW)
   --------------------------------------------------------------------- */

-- 1) IN: меню салатів і десертів
CREATE OR REPLACE VIEW v_salads_and_desserts AS
SELECT d.name, d.price
FROM dish d
WHERE d.category_id IN (
    SELECT category_id
    FROM dish_category
    WHERE name IN ('Салати', 'Десерти')
);

-- 2) ANY + ALL: страви дорожчі за найдешевший напій (> ANY),
--    але не дорожчі за кожен із салатів, тобто не вище ціни
--    найдешевшого салату (<= ALL)
CREATE OR REPLACE VIEW v_mid_price_dishes AS
SELECT d.name, d.price
FROM dish d
WHERE d.price > ANY (
        SELECT d2.price
        FROM dish d2
        JOIN dish_category c ON c.category_id = d2.category_id
        WHERE c.name = 'Напої'
    )
  AND d.price <= ALL (
        SELECT d3.price
        FROM dish d3
        JOIN dish_category c ON c.category_id = d3.category_id
        WHERE c.name = 'Салати'
    );

-- 3) EXISTS: офіціанти, які вже приймали хоча б одне замовлення
CREATE OR REPLACE VIEW v_active_waiters AS
SELECT e.employee_id, e.full_name
FROM employee e
JOIN job_position p ON p.position_id = e.position_id
WHERE p.title = 'Офіціант'
  AND EXISTS (
        SELECT 1
        FROM customer_order o
        WHERE o.waiter_id = e.employee_id
    );

-- 4) WITH CHECK OPTION: дорогі страви (від 100 грн).
--    Через це представлення не вийде додати або змінити страву так,
--    щоб її ціна стала меншою за 100.
CREATE OR REPLACE VIEW v_expensive_dishes AS
SELECT dish_id, category_id, name, price
FROM dish
WHERE price >= 100
WITH CHECK OPTION;

SELECT * FROM v_salads_and_desserts;
SELECT * FROM v_mid_price_dishes;
SELECT * FROM v_active_waiters;
SELECT * FROM v_expensive_dishes;

/* Перевірка CHECK OPTION (запустіть окремо — запит має завершитись помилкою
   «CHECK OPTION failed», і це правильна поведінка):

   INSERT INTO v_expensive_dishes (category_id, name, price)
   VALUES (7, 'Мінеральна вода', 30);

   Те саме для UPDATE:
   UPDATE v_expensive_dishes SET price = 90 WHERE name = 'Грецький салат';
*/


/* ---------------------------------------------------------------------
   2. ВКЛАДЕНІ ПІДЗАПИТИ: у SELECT, FROM та WHERE
   --------------------------------------------------------------------- */

-- Підзапит у SELECT: ціна кожної страви поруч із середньою ціною меню
SELECT d.name,
       d.price,
       (SELECT ROUND(AVG(price), 2) FROM dish) AS avg_menu_price
FROM dish d;

-- Підзапит у FROM: середня та максимальна кількість замовлень на офіціанта
SELECT ROUND(AVG(t.orders_count), 2) AS avg_orders,
       MAX(t.orders_count)           AS max_orders
FROM (
    SELECT waiter_id, COUNT(*) AS orders_count
    FROM customer_order
    GROUP BY waiter_id
) AS t;

-- Підзапит у WHERE: страви, дорожчі за середню ціну меню
SELECT d.name, d.price
FROM dish d
WHERE d.price > (SELECT AVG(price) FROM dish)
ORDER BY d.price DESC;


/* ---------------------------------------------------------------------
   3. INSERT, UPDATE, DELETE З ПІДЗАПИТАМИ
   --------------------------------------------------------------------- */

-- INSERT ... SELECT: усіх офіціантів ставимо на новорічну зміну 31.12.2026
INSERT INTO work_schedule (employee_id, work_date)
SELECT e.employee_id, '2026-12-31'
FROM employee e
WHERE e.position_id = (SELECT position_id FROM job_position WHERE title = 'Офіціант');

-- UPDATE з підзапитом: десерти дорожчають на 10 грн
UPDATE dish
SET price = price + 10
WHERE category_id IN (
    SELECT category_id
    FROM dish_category
    WHERE name = 'Десерти'
);

-- DELETE з підзапитом: новорічні зміни скасовано — прибираємо їх з розкладу
DELETE FROM work_schedule
WHERE work_date = '2026-12-31'
  AND employee_id IN (
      SELECT e.employee_id
      FROM employee e
      JOIN job_position p ON p.position_id = e.position_id
      WHERE p.title = 'Офіціант'
  );
