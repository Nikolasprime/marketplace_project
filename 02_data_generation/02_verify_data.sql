-- 1. Сводка по количеству строк во всех таблицах
SELECT 'users' AS table_name, COUNT(*) FROM users
UNION ALL SELECT 'categories', COUNT(*) FROM categories
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'addresses', COUNT(*) FROM addresses
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'stock', COUNT(*) FROM stock
UNION ALL SELECT 'carts', COUNT(*) FROM carts
UNION ALL SELECT 'cart_items', COUNT(*) FROM cart_items
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'deliveries', COUNT(*) FROM deliveries
UNION ALL SELECT 'reviews', COUNT(*) FROM reviews
ORDER BY table_name;

-- 2. Распределение заказов по покупателям (проверка, что все не у одного)
SELECT COUNT(*) AS покупателей_с_заказами,
       MIN(cnt) AS мин_заказов,
       MAX(cnt) AS макс_заказов,
       ROUND(AVG(cnt), 1) AS среднее
FROM (SELECT user_id, COUNT(*) cnt FROM orders GROUP BY user_id) t;

-- 3. Проверка соответствия цен в позициях заказа текущим ценам товаров
SELECT COUNT(*) AS расхождений
FROM order_items oi
JOIN products p ON p.id = oi.product_id
WHERE oi.unit_price <> p.price;

-- 4. Распределение количества позиций в заказах
SELECT позиций_в_заказе, COUNT(*) AS заказов
FROM (SELECT order_id, COUNT(*) позиций_в_заказе
      FROM order_items GROUP BY order_id) t
GROUP BY позиций_в_заказе
ORDER BY позиций_в_заказе;

-- 5. Проверка суммы заказов
SELECT COUNT(*) AS расхождений
FROM orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS total
    FROM order_items GROUP BY order_id
) s ON s.order_id = o.id
WHERE o.total_amount <> COALESCE(s.total, 0);

-- 6. Проверка наличия платежей и доставок для всех заказов
SELECT
    (SELECT COUNT(*) FROM orders o
     WHERE NOT EXISTS (SELECT 1 FROM payments p WHERE p.order_id = o.id)) AS без_платежа,
    (SELECT COUNT(*) FROM orders o
     WHERE NOT EXISTS (SELECT 1 FROM deliveries d WHERE d.order_id = o.id)) AS без_доставки;
