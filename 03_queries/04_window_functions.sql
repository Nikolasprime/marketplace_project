-- 1. Ранжирование (ROW_NUMBER, RANK, DENSE_RANK)
WITH ranked_products AS (
    SELECT 
        c.name AS категория,
        p.title AS товар,
        p.price AS цена,
        ROW_NUMBER() OVER (PARTITION BY c.id ORDER BY p.price DESC) AS row_num,
        RANK() OVER (PARTITION BY c.id ORDER BY p.price DESC) AS rank_num,
        DENSE_RANK() OVER (PARTITION BY c.id ORDER BY p.price DESC) AS dense_rank_num
    FROM products p
    JOIN categories c ON c.id = p.category_id
    WHERE c.parent_id IS NOT NULL
)
SELECT * FROM ranked_products
WHERE row_num <= 3
ORDER BY категория, цена DESC;

-- 2. Топ-3 товара в каждой категории 
WITH ranked_products AS (
    SELECT 
        c.name AS категория,
        p.title AS товар,
        p.price AS цена,
        DENSE_RANK() OVER (PARTITION BY c.id ORDER BY p.price DESC) AS price_rank
    FROM products p
    JOIN categories c ON c.id = p.category_id
    WHERE c.parent_id IS NOT NULL
)
SELECT категория, товар, цена, price_rank
FROM ranked_products
WHERE price_rank <= 3
ORDER BY категория, цена DESC;

-- 3. Нарастающий итог выручки по дням
WITH daily_revenue AS (
    SELECT 
        o.created_at::date AS день,
        SUM(oi.quantity * oi.unit_price) AS выручка_за_день
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.status IN ('paid', 'shipped', 'delivered')
    GROUP BY o.created_at::date
)
SELECT 
    день, 
    выручка_за_день,
    SUM(выручка_за_день) OVER (
        ORDER BY день
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS нарастающий_итог
FROM daily_revenue
ORDER BY день;

-- 4. Доля выручки продавца в категории
WITH seller_category_revenue AS (
    SELECT 
        c.name AS категория,
        s.store_name AS магазин,
        SUM(oi.quantity * oi.unit_price) AS выручка_продавца
    FROM sellers s
    JOIN products p ON p.seller_id = s.id
    JOIN categories c ON c.id = p.category_id
    JOIN order_items oi ON oi.product_id = p.id
    JOIN orders o ON o.id = oi.order_id
    WHERE o.status IN ('paid', 'shipped', 'delivered')
    GROUP BY c.name, s.store_name
)
SELECT 
    категория, 
    магазин,
    выручка_продавца,
    SUM(выручка_продавца) OVER (PARTITION BY категория) AS выручка_категории,
    ROUND(
        выручка_продавца * 100.0 / SUM(выручка_продавца) OVER (PARTITION BY категория), 
        2
    ) AS доля_в_категории_проц
FROM seller_category_revenue
ORDER BY категория, выручка_продавца DESC;

-- 5. Прирост выручки к предыдущему дню (LAG)
WITH daily_revenue AS (
    SELECT 
        o.created_at::date AS день,
        SUM(oi.quantity * oi.unit_price) AS выручка_за_день
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.status IN ('paid', 'shipped', 'delivered')
    GROUP BY o.created_at::date
)
SELECT 
    день,
    выручка_за_день,
    LAG(выручка_за_день) OVER (ORDER BY день) AS выручка_вчера,
    ROUND(
        выручка_за_день - COALESCE(LAG(выручка_за_день) OVER (ORDER BY день), 0),
        2
    ) AS прирост_к_вчера
FROM daily_revenue
ORDER BY день;

-- 6. Сравнение GROUP BY и оконной функции
-- Способ 1: Через GROUP BY + JOIN
WITH category_avg AS (
    SELECT category_id, AVG(price) AS avg_price
    FROM products
    GROUP BY category_id
)
SELECT 
    p.title, p.price,
    ROUND(c.avg_price, 2) AS средняя_цена_в_категории
FROM products p
JOIN category_avg c ON c.category_id = p.category_id
ORDER BY p.category_id, p.price DESC
LIMIT 10;

-- Способ 2: Через оконную функцию (короче и быстрее)
SELECT 
    p.title, p.price,
    ROUND(AVG(p.price) OVER (PARTITION BY p.category_id), 2) AS средняя_цена_в_категории
FROM products p
ORDER BY p.category_id, p.price DESC
LIMIT 10;
