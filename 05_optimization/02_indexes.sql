-- 1. Создание B-tree индексов для типовых запросов
-- Частичный индекс для поиска активных товаров по категории
CREATE INDEX IF NOT EXISTS idx_products_active_category 
ON products(category_id) WHERE is_active = TRUE;

-- Составной индекс для сортировки внутри категории
CREATE INDEX IF NOT EXISTS idx_products_category_price 
ON products(category_id, price);

-- Индексы по внешним ключам для быстрых JOIN
CREATE INDEX IF NOT EXISTS idx_products_seller 
ON products(seller_id);

CREATE INDEX IF NOT EXISTS idx_order_items_product 
ON order_items(product_id);

-- 2. Создание GIN-индекса для JSONB
CREATE INDEX IF NOT EXISTS idx_products_attributes_gin 
ON products USING GIN (attributes);

-- 3. Анализ планов (EXPLAIN ANALYZE)

-- Пример 1: Использование частичного B-tree индекса
EXPLAIN ANALYZE
SELECT id, title, price 
FROM products 
WHERE category_id = 5 AND is_active = TRUE;

-- Пример 2: Поиск по JSONB с GIN-индексом
-- На маленьких данных может быть Seq Scan, на больших данных 
-- планировщик выберет Bitmap Index Scan
EXPLAIN ANALYZE
SELECT title, price 
FROM products 
WHERE attributes @> '{"color": "black"}';

-- Пример 3: Демонстрация работы GIN (принудительное отключение Seq Scan)
SET enable_seqscan = OFF;

EXPLAIN ANALYZE
SELECT title, price 
FROM products 
WHERE attributes @> '{"color": "black"}';

SET enable_seqscan = ON;

-- Пример 4: Извлечение JSONB (операторы -> и ->>)
SELECT 
    p.title AS товар,
    p.attributes ->> 'color' AS цвет_текст,
    p.attributes -> 'pages' AS страницы_json
FROM products p
WHERE p.attributes ? 'color'
LIMIT 5;
