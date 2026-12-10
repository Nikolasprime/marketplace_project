-- 1. Вывод уникальных категорий с псевдонимами 
SELECT DISTINCT 
    name AS категория
FROM categories
ORDER BY категория;

-- 2. Фильтрация по диапазону и сортировка
SELECT 
    title AS товар, 
    price AS цена
FROM products
WHERE price BETWEEN 3000 AND 7000
  AND is_active = TRUE
ORDER BY price
LIMIT 15;

-- 3. Фильтрация с оператором IN (выбор товаров из нескольких категорий)
SELECT 
    p.title AS товар,
    c.name AS категория
FROM products p
JOIN categories c ON c.id = p.category_id
WHERE c.name IN ('Смартфоны', 'Ноутбуки', 'Наушники')
ORDER BY c.name, p.title
LIMIT 15;

-- 4. Фильтрация с LIKE (поиск по названию)
SELECT 
    title AS товар, 
    price AS цена
FROM products
WHERE title ILIKE '%товар%'
ORDER BY price DESC
LIMIT 15;

-- 5. Многоусловная фильтрация 
SELECT DISTINCT
    oi.quantity AS количество,
    o.total_amount AS сумма
FROM order_items oi
JOIN orders o ON o.id = oi.order_id
WHERE (oi.quantity >= 2 OR o.total_amount > 20000)
  AND o.total_amount > 10000
ORDER BY o.total_amount DESC
LIMIT 15;

-- 6. Сортировка по нескольким столбцам и пагинация
SELECT 
    title AS товар, 
    price AS цена,
    is_active AS активен
FROM products
WHERE is_active = TRUE
ORDER BY price DESC, title ASC
LIMIT 10 OFFSET 0;
