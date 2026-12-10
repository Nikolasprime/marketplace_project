-- 1. Функция атомарного оформления заказа
-- Если товара не хватает, выбрасывается исключение и транзакция откатывается
CREATE OR REPLACE FUNCTION place_order(
    p_user_id BIGINT, 
    p_product_id BIGINT, 
    p_quantity INT
) 
RETURNS BIGINT AS $$
DECLARE
    v_order_id BIGINT;
    v_price NUMERIC(12, 2);
    v_stock_qty INT;
BEGIN
    SELECT p.price, s.quantity INTO v_price, v_stock_qty
    FROM products p
    JOIN stock s ON s.product_id = p.id
    WHERE p.id = p_product_id;

    IF v_price IS NULL THEN
        RAISE EXCEPTION 'Товар с ID % не найден', p_product_id;
    END IF;

    IF v_stock_qty < p_quantity THEN
        RAISE EXCEPTION 'Недостаточно товара (ID %). На складе: %, Запрошено: %', 
            p_product_id, v_stock_qty, p_quantity;
    END IF;

    INSERT INTO orders (user_id, status, total_amount)
    VALUES (p_user_id, 'created', 0)
    RETURNING id INTO v_order_id;

    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (v_order_id, p_product_id, p_quantity, v_price);

    UPDATE orders 
    SET total_amount = v_price * p_quantity
    WHERE id = v_order_id;

    UPDATE stock 
    SET quantity = quantity - p_quantity
    WHERE product_id = p_product_id;

    RETURN v_order_id;
END;
$$ LANGUAGE plpgsql;

-- 2. Функция расчета выручки продавца за период
CREATE OR REPLACE FUNCTION get_seller_revenue(
    p_seller_id BIGINT,
    p_date_from DATE,
    p_date_to DATE
)
RETURNS NUMERIC AS $$
DECLARE
    v_revenue NUMERIC(12, 2);
BEGIN
    SELECT COALESCE(SUM(oi.quantity * oi.unit_price), 0)
    INTO v_revenue
    FROM sellers s
    JOIN products p ON p.seller_id = s.id
    JOIN order_items oi ON oi.product_id = p.id
    JOIN orders o ON o.id = oi.order_id
    WHERE s.id = p_seller_id
      AND o.status IN ('paid', 'shipped', 'delivered')
      AND o.created_at::date BETWEEN p_date_from AND p_date_to;

    RETURN v_revenue;
END;
$$ LANGUAGE plpgsql;
