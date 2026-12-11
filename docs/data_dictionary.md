# Словарь данных

В данном разделе представлено описание всех таблиц базы данных маркетплейса, их назначение, ключевые поля, типы данных и ограничения.

## Сущности и таблицы

| Таблица | Назначение | Ключевые поля | Особенности и ограничения |
| :--- | :--- | :--- | :--- |
| `users` | Учетные записи пользователей (покупатели, продавцы, админы) | `id` (PK), `email` (UNIQUE), `role` | `CHECK` на роль: `customer`, `seller`, `admin`. |
| `sellers` | Магазины, принадлежащие продавцам | `id` (PK), `user_id` (FK, UNIQUE) | Один пользователь может владеть только одним магазином. |
| `categories` | Иерархический справочник категорий | `id` (PK), `parent_id` (FK, самоссылка) | Дерево категорий (список смежности). |
| `products` | Карточки товаров | `id` (PK), `seller_id` (FK), `category_id` (FK), `price` | `CHECK (price > 0)`. Поле `is_active` для скрытия товара. **JSONB-поле `attributes`** для характеристик. **Поле `rating`** (денормализация). |
| `stock` | Складские остатки | `product_id` (PK, FK) | `CHECK (quantity >= 0)`. Связь 1:1 с товаром. |
| `carts` | Корзины покупателей | `id` (PK), `user_id` (FK, UNIQUE) | Один пользователь — одна корзина. |
| `cart_items` | Позиции в корзине (M:N) | `(cart_id, product_id)` (PK) | `CHECK (quantity > 0)`. |
| `orders` | Заказы | `id` (PK), `user_id` (FK), `status`, `total_amount` | `CHECK (total_amount >= 0)`. Статусы: `created`, `paid`, `shipped`, `delivered`, `cancelled`. |
| `order_items` | Позиции заказа (M:N) | `(order_id, product_id)` (PK) | `CHECK (quantity > 0)`, `unit_price > 0`. |
| `payments` | Платежи по заказам | `id` (PK), `order_id` (FK, UNIQUE) | Связь 1:1 с заказом. `CHECK (amount > 0)`. |
| `reviews` | Отзывы и оценки товаров | `id` (PK), `user_id` (FK), `product_id` (FK) | `CHECK (score BETWEEN 1 AND 5)`. `UNIQUE (user_id, product_id)`. |
| `addresses` | Адреса пользователей | `id` (PK), `user_id` (FK) | `UNIQUE (user_id, city, street, house, apartment)`. |
| `deliveries` | Доставки | `id` (PK), `order_id` (FK, UNIQUE), `address_id` (FK) | Связь 1:1 с заказом. Статусы: `pending`, `shipped`, `delivered`. |

## Серверные объекты (Бизнес-логика)

### Представления (Views)
*   **`v_product_ratings`**: Скрывает `LEFT JOIN` отзывов и агрегацию. Выводит карточку товара (название, магазин, категория) с подсчитанным количеством отзывов и средним баллом.
*   **`v_seller_sales`**: Аналитическая сводка по продавцам. Выводит общее количество заказов, суммарную выручку и средний чек по каждому магазину.

### Функции (PL/pgSQL)
*   **`place_order(p_user_id, p_product_id, p_quantity)`**: Атомарно оформляет заказ. Проверяет остатки на складе, создает запись в `orders` и `order_items`, списывает товар из `stock`. При нехватке товара вызывает `RAISE EXCEPTION`, что приводит к полному откату транзакции (атомарность).
*   **`get_seller_revenue(p_seller_id, p_date_from, p_date_to)`**: Возвращает суммарную выручку конкретного продавца за указанный период времени.

<img width="952" height="884" alt="image" src="https://github.com/user-attachments/assets/70b4406d-c8d0-4b5a-9f03-825b103a458b" />


### Триггеры
*   **`trg_log_price_change`**: Триггер аудита. Срабатывает перед `UPDATE` таблицы `products`. Если значение `price` изменилось, записывает старую и новую цену в таблицу журнала `product_price_audit`.
*   **`trg_refresh_product_rating`**: Триггер денормализации. Срабатывает после `INSERT`, `UPDATE` или `DELETE` в таблице `reviews`. Автоматически пересчитывает средний рейтинг товара и обновляет поле `rating` в таблице `products`.
