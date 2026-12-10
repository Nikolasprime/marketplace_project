-- 1. JOIN 3-х таблиц (товары, категории, магазины)
SELECT 
    p.title AS товар,
    p.price AS цена,
    c.id AS категория,
    s.store_name AS магазин
FROM products p
JOIN categories c ON c.id = p.category_id
JOIN sellers s ON s.id = p.seller_id
WHERE p.is_active = TRUE
ORDER BY p.price DESC
LIMIT 30;

-- 2. LEFT JOIN (анти-джойн: товары без отзывов)
SELECT 
    p.id,
    p.title AS товар,
    s.store_name AS магазин,
    r.id AS отзыв
FROM products p
JOIN sellers s ON s.id = p.seller_id
LEFT JOIN reviews r ON r.product_id = p.id
WHERE r.id IS NULL
LIMIT 30;

-- 3. GROUP BY и агрегация (количество товаров и средняя цена по категориям)
SELECT 
    c.name AS категория,
    COUNT(p.id) AS количество_товаров,
    ROUND(AVG(p.price), 2) AS средняя_цена
FROM categories c
JOIN products p ON p.category_id = c.id
GROUP BY c.name
ORDER BY средняя_цена DESC;

-- 4. HAVING (фильтрация сгруппированных строк)
SELECT 
    s.store_name AS продавец,
    COUNT(DISTINCT oi.order_id) AS заказов,
    SUM(oi.quantity * oi.unit_price) AS выручка
FROM sellers s
JOIN products p ON p.seller_id = s.id
JOIN order_items oi ON oi.product_id = p.id
GROUP BY s.store_name
HAVING SUM(oi.quantity * oi.unit_price) > 50000
ORDER BY выручка DESC;

-- 5. Скалярный подзапрос (товары дороже средней цены)
SELECT 
    title AS товар,
    price AS цена,
    (SELECT ROUND(AVG(price), 2) FROM products) AS средняя_цена
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC
LIMIT 30;

-- 6. Подзапрос с IN (покупатели с отмененными заказами)
SELECT 
    u.id,
    u.full_name AS покупатель,
    u.email
FROM users u
WHERE u.id IN (
    SELECT o.user_id
    FROM orders o
    WHERE o.status = 'cancelled'
)
ORDER BY u.id
LIMIT 30;

-- 7. Подзапрос с EXISTS (товары, которые хотя бы раз покупали)
SELECT 
    p.id,
    p.title AS товар
FROM products p
WHERE EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.product_id = p.id
)
ORDER BY p.id
LIMIT 30;

-- 8. CTE для разбиения сложного запроса (Топ-5 категорий по выручке)
WITH product_revenue AS (
    SELECT 
        p.id AS product_id,
        p.title AS товар,
        p.category_id,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM order_items oi
    JOIN products p ON p.id = oi.product_id
    GROUP BY p.id, p.title, p.category_id
),
category_revenue AS (
    SELECT 
        c.id AS category_id,
        c.name AS категория,
        SUM(pr.revenue) AS revenue
    FROM product_revenue pr
    JOIN categories c ON c.id = pr.category_id
    GROUP BY c.id, c.name
),
top_categories AS (
    SELECT category_id, категория, revenue
    FROM category_revenue
    ORDER BY revenue DESC
    LIMIT 5
)
SELECT 
    tc.категория,
    pr.товар,
    ROUND(pr.revenue, 2) AS выручка_товара
FROM top_categories tc
JOIN product_revenue pr ON pr.category_id = tc.category_id
ORDER BY tc.revenue DESC, pr.revenue DESC;

-- 9. Рекурсивный CTE для обхода дерева категорий
WITH RECURSIVE category_tree AS (
    SELECT 
        id, parent_id, name, 1 AS level, name::text AS path
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT 
        c.id, c.parent_id, c.name, ct.level + 1, ct.path || ' → ' || c.name
    FROM categories c
    JOIN category_tree ct ON ct.id = c.parent_id
)
SELECT 
    level,
    path AS полный_путь,
    name AS категория
FROM category_tree
ORDER BY path;
