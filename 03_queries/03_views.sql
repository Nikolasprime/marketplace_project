-- 1. Представление: Рейтинг товаров
CREATE OR REPLACE VIEW v_product_ratings AS
SELECT 
    p.id AS product_id,
    p.title AS товар,
    s.store_name AS магазин,
    c.name AS категория,
    COUNT(r.id) AS отзывов,
    ROUND(AVG(r.score), 2) AS средний_балл
FROM products p
JOIN sellers s ON s.id = p.seller_id
JOIN categories c ON c.id = p.category_id
LEFT JOIN reviews r ON r.product_id = p.id
GROUP BY p.id, p.title, s.store_name, c.name;

-- Обращение к представлению
SELECT товар, магазин, отзывов, средний_балл
FROM v_product_ratings
WHERE отзывов >= 3 AND средний_балл >= 4.5
ORDER BY средний_балл DESC
LIMIT 10;

-- 2. Представление: Сводка по продавцам (выручка, заказы, средний чек)
CREATE OR REPLACE VIEW v_seller_sales AS
SELECT 
    s.id AS seller_id,
    s.store_name AS магазин,
    COUNT(DISTINCT oi.order_id) AS заказов,
    SUM(oi.quantity * oi.unit_price) AS выручка,
    ROUND(
        SUM(oi.quantity * oi.unit_price) / NULLIF(COUNT(DISTINCT oi.order_id), 0), 
        2
    ) AS средний_чек
FROM sellers s
JOIN products p ON p.seller_id = s.id
JOIN order_items oi ON oi.product_id = p.id
GROUP BY s.id, s.store_name;

-- Обращение к представлению
SELECT магазин, заказов, выручка, средний_чек
FROM v_seller_sales
ORDER BY выручка DESC
LIMIT 10;
