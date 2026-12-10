ALTER TABLE products ADD COLUMN IF NOT EXISTS attributes JSONB;

-- Характеристики для разных категорий (Электроника)
UPDATE products p
SET attributes = jsonb_build_object(
    'color', (ARRAY['black', 'white', 'silver', 'gold'])[1 + (p.id % 4)],
    'warranty_months', 12 + (p.id % 12),
    'is_original', true
)
FROM categories c
WHERE p.category_id = c.id AND c.parent_id = (SELECT id FROM categories WHERE name = 'Электроника');

-- Характеристики для Одежды
UPDATE products p
SET attributes = jsonb_build_object(
    'size', (ARRAY['S', 'M', 'L', 'XL'])[1 + (p.id % 4)],
    'material', (ARRAY['cotton', 'polyester', 'wool', 'silk'])[1 + (p.id % 4)],
    'gender', (ARRAY['male', 'female', 'unisex'])[1 + (p.id % 3)]
)
FROM categories c
WHERE p.category_id = c.id AND c.parent_id = (SELECT id FROM categories WHERE name = 'Одежда');

-- Характеристики для Книг
UPDATE products p
SET attributes = jsonb_build_object(
    'pages', 100 + (p.id % 500),
    'language', 'ru',
    'cover', (ARRAY['hard', 'soft'])[1 + (p.id % 2)]
)
FROM categories c
WHERE p.category_id = c.id AND c.parent_id = (SELECT id FROM categories WHERE name = 'Книги');

-- Остальные (Дом и сад, Спорт)
UPDATE products p
SET attributes = jsonb_build_object(
    'weight_kg', ROUND((p.id % 50)::numeric / 10, 1),
    'fragile', (p.id % 2 = 0)
)
WHERE p.attributes IS NULL;
