-- ==========================================
-- ЧАСТЬ 1: Аудит изменения цен товаров
-- ==========================================

-- Таблица-журнал
CREATE TABLE IF NOT EXISTS product_price_audit (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id BIGINT NOT NULL,
    old_price NUMERIC(12, 2),
    new_price NUMERIC(12, 2),
    changed_at TIMESTAMPTZ DEFAULT now(),
    changed_by TEXT DEFAULT current_user
);

-- Функция логирования
CREATE OR REPLACE FUNCTION log_price_change()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.price <> NEW.price THEN
        INSERT INTO product_price_audit (product_id, old_price, new_price)
        VALUES (NEW.id, OLD.price, NEW.price);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Сам триггер
DROP TRIGGER IF EXISTS trg_log_price_change ON products;
CREATE TRIGGER trg_log_price_change
BEFORE UPDATE ON products
FOR EACH ROW
EXECUTE FUNCTION log_price_change();


-- ==========================================
-- ЧАСТЬ 2: Денормализация (Рейтинг товара)
-- ==========================================

ALTER TABLE products ADD COLUMN IF NOT EXISTS rating NUMERIC(3, 2) DEFAULT 0;

-- Функция пересчета
CREATE OR REPLACE FUNCTION refresh_product_rating()
RETURNS TRIGGER AS $$
DECLARE
    v_target_product_id BIGINT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_target_product_id := OLD.product_id;
    ELSE
        v_target_product_id := NEW.product_id;
    END IF;

    UPDATE products
    SET rating = COALESCE((
        SELECT ROUND(AVG(score), 2) 
        FROM reviews 
        WHERE product_id = v_target_product_id
    ), 0)
    WHERE id = v_target_product_id;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Сам триггер на все операции с отзывами
DROP TRIGGER IF EXISTS trg_refresh_product_rating ON reviews;
CREATE TRIGGER trg_refresh_product_rating
AFTER INSERT OR UPDATE OR DELETE ON reviews
FOR EACH ROW
EXECUTE FUNCTION refresh_product_rating();
