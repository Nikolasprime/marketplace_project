-- Очистка таблиц перед наполнением 
TRUNCATE TABLE
    deliveries, addresses, reviews, payments,
    order_items, orders, cart_items, carts,
    stock, products, categories, sellers, users
RESTART IDENTITY CASCADE;

-- ---------------------------------------------------------
-- 1. Пользователи (180 покупателей + 40 продавцов + 5 админов)
-- ---------------------------------------------------------
INSERT INTO users (full_name, email, phone, role, created_at)
SELECT
    'Пользователь ' || g,
    'user' || g || '@marketplace.ru',
    '+7' || (9000000000 + g)::text,
    CASE
        WHEN g <= 180 THEN 'customer'
        WHEN g <= 220 THEN 'seller'
        ELSE 'admin'
    END,
    now() - ((g * 7) % 365 || ' days')::interval
FROM generate_series(1, 225) AS g;

-- ---------------------------------------------------------
-- 2. Категории (5 корней + 20 подкатегорий)
-- ---------------------------------------------------------
INSERT INTO categories (parent_id, name)
SELECT NULL, name
FROM (VALUES
    ('Электроника'), ('Одежда'), ('Книги'), ('Дом и сад'), ('Спорт')
) AS t(name);

INSERT INTO categories (parent_id, name)
SELECT p.id, t.name
FROM (VALUES
    ('Электроника', 'Смартфоны'), ('Электроника', 'Ноутбуки'),
    ('Электроника', 'Наушники'), ('Электроника', 'Телевизоры'),
    ('Электроника', 'Планшеты'), ('Одежда', 'Мужская одежда'),
    ('Одежда', 'Женская одежда'), ('Одежда', 'Обувь'),
    ('Одежда', 'Аксессуары'), ('Книги', 'Художественная литература'),
    ('Книги', 'Научная литература'), ('Книги', 'Учебники'),
    ('Книги', 'Детские книги'), ('Дом и сад', 'Мебель'),
    ('Дом и сад', 'Бытовая техника'), ('Дом и сад', 'Посуда'),
    ('Дом и сад', 'Текстиль'), ('Спорт', 'Тренажёры'),
    ('Спорт', 'Спортивное питание'), ('Спорт', 'Экипировка')
) AS t(parent_name, name)
JOIN categories p ON p.name = t.parent_name AND p.parent_id IS NULL;

-- ---------------------------------------------------------
-- 3. Продавцы (магазины для пользователей с ролью seller)
-- ---------------------------------------------------------
INSERT INTO sellers (user_id, store_name, description, created_at)
SELECT
    u.id,
    'Магазин ' || u.id,
    'Описание магазина ' || u.id,
    u.created_at + interval '1 day'
FROM users u
WHERE u.role = 'seller';

-- ---------------------------------------------------------
-- 4. Адреса (каждому покупателю 1..2 адреса)
-- ---------------------------------------------------------
INSERT INTO addresses (user_id, city, street, house, apartment)
SELECT
    u.id,
    (ARRAY['Москва','Санкт-Петербург','Казань','Новосибирск','Екатеринбург'])[1 + ((u.id + n) % 5)],
    'ул. Тестовая',
    ((u.id * 3 + n) % 100 + 1)::text,
    CASE WHEN (u.id + n) % 3 = 0 THEN NULL
         ELSE ((u.id * 7 + n) % 200 + 1)::text END
FROM users u
CROSS JOIN generate_series(1, 2) AS n
WHERE u.role = 'customer' AND (n = 1 OR u.id % 2 = 1);

-- ---------------------------------------------------------
-- 5. Товары (1500 штук, распределены по продавцам и подкатегориям)
-- ---------------------------------------------------------
WITH subcats AS (
    SELECT id, row_number() OVER (ORDER BY id) - 1 AS rn, COUNT(*) OVER () AS cnt
    FROM categories WHERE parent_id IS NOT NULL
),
sellers_list AS (
    SELECT id, row_number() OVER (ORDER BY id) - 1 AS rn, COUNT(*) OVER () AS cnt
    FROM sellers
)
INSERT INTO products (seller_id, category_id, title, description, price, is_active, created_at)
SELECT
    sl.id,
    sc.id,
    'Товар №' || g,
    'Описание товара ' || g,
    (500 + (g * 137) % 99000)::numeric(12,2),
    ((g % 10) <> 0), -- ~10% неактивных
    now() - ((g * 11) % 365 || ' days')::interval
FROM generate_series(1, 1500) AS g
JOIN subcats sc      ON sc.rn = (g % sc.cnt)
JOIN sellers_list sl ON sl.rn = (g % sl.cnt);

-- ---------------------------------------------------------
-- 6. Складские остатки
-- ---------------------------------------------------------
INSERT INTO stock (product_id, quantity, updated_at)
SELECT id, ((id * 17) % 100), now() - ((id * 3) % 30 || ' days')::interval
FROM products;

-- ---------------------------------------------------------
-- 7. Корзины и позиции корзин
-- ---------------------------------------------------------
INSERT INTO carts (user_id, created_at)
SELECT u.id, now() - ((u.id * 5) % 30 || ' days')::interval
FROM users u
WHERE u.role = 'customer' AND u.id % 5 <> 0;

INSERT INTO cart_items (cart_id, product_id, quantity)
SELECT c.id, p.id, 1 + ((c.id + p.id) % 4)
FROM carts c
CROSS JOIN LATERAL (
    SELECT id FROM products
    ORDER BY (id * 31 + c.id * 7) % 100000
    LIMIT 3
) p
ON CONFLICT (cart_id, product_id) DO NOTHING;

-- ---------------------------------------------------------
-- 8. Заказы (2000, равномерно по покупателям)
-- ---------------------------------------------------------
INSERT INTO orders (user_id, status, total_amount, created_at)
SELECT
    1 + (g % 180) AS user_id,
    (ARRAY['created','paid','shipped','delivered','cancelled'])[1 + (g % 5)],
    0,
    now() - ((g * 13) % 365 || ' days')::interval
FROM generate_series(1, 2000) AS g;

-- ---------------------------------------------------------
-- 9. Позиции заказов (по 3 разные позиции на заказ)
-- ---------------------------------------------------------
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.id, p.id, 1 + ((o.id + p.id) % 3), p.price
FROM orders o
CROSS JOIN LATERAL (
    SELECT id, price FROM products
    WHERE is_active
    ORDER BY (id * 53 + o.id * 29) % 100000
    LIMIT 3
) p
ON CONFLICT (order_id, product_id) DO NOTHING;

-- ---------------------------------------------------------
-- 10. Обновление итоговой суммы заказов
-- ---------------------------------------------------------
UPDATE orders o
SET total_amount = COALESCE(s.total, 0)
FROM (
    SELECT order_id, SUM(quantity * unit_price) AS total
    FROM order_items GROUP BY order_id
) s
WHERE o.id = s.order_id;

-- ---------------------------------------------------------
-- 11. Платежи
-- ---------------------------------------------------------
INSERT INTO payments (order_id, amount, status, paid_at)
SELECT
    o.id,
    o.total_amount,
    CASE
        WHEN o.status IN ('paid','shipped','delivered') THEN 'success'
        WHEN o.status = 'cancelled' THEN 'failed'
        ELSE 'pending'
    END,
    CASE
        WHEN o.status IN ('paid','shipped','delivered')
            THEN o.created_at + interval '1 hour'
        ELSE NULL
    END
FROM orders o
WHERE o.total_amount > 0;

-- ---------------------------------------------------------
-- 12. Доставки
-- ---------------------------------------------------------
INSERT INTO deliveries (order_id, address_id, delivery_status, delivery_date)
SELECT
    o.id,
    a.id,
    CASE
        WHEN o.status = 'delivered' THEN 'delivered'
        WHEN o.status = 'shipped' THEN 'shipped'
        WHEN o.status = 'cancelled' THEN 'cancelled'
        ELSE 'pending'
    END,
    CASE WHEN o.status = 'delivered'
        THEN o.created_at + interval '3 days'
        ELSE NULL END
FROM orders o
CROSS JOIN LATERAL (
    SELECT id FROM addresses
    WHERE user_id = o.user_id
    ORDER BY id
    LIMIT 1
) a;

-- ---------------------------------------------------------
-- 13. Отзывы (5000 штук)
-- ---------------------------------------------------------
INSERT INTO reviews (user_id, product_id, score, comment, created_at)
SELECT
    1 + ((g * 7) % 180) AS user_id,
    1 + ((g * 11) % 1500) AS product_id,
    1 + (g % 5),
    (ARRAY['Отличный товар!','Всё понравилось','Соответствует описанию',
           'Быстрая доставка','Рекомендую','Среднее качество',
           'Не оправдал ожиданий'])[1 + (g % 7)],
    now() - ((g * 19) % 365 || ' days')::interval
FROM generate_series(1, 5000) AS g
ON CONFLICT (user_id, product_id) DO NOTHING;
