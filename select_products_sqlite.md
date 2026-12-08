# SELECT в SQLite на примере таблиц products и orders

Инструкция по оператору `SELECT`: как читать данные. Разобраны все основные части синтаксиса — от `WHERE` и `ORDER BY` до оконных функций, — а затем `JOIN`: соединение двух таблиц. Для джойнов создана вторая таблица `orders` со связью к `products` (раздел 12).

- **СУБД:** SQLite. Для `RIGHT JOIN` и `FULL OUTER JOIN` нужен SQLite 3.39 или новее, для оконных функций — 3.25. В DBeaver у вас драйвер с SQLite 3.54, всё поддерживается.
- **`SELECT` ничего не меняет в базе** — это оператор чтения, поэтому на нём можно спокойно экспериментировать (в отличие от `UPDATE`).
- **Числа в примерах** взяты из реальной базы `learning.db` (1000 товаров) и из заполнения случайными заказами. Числа по товарам совпадут с вашими, пока вы не меняли `products`. Числа по заказам **у вас будут другими** — заказы генерируются случайно.

## 1. Что делает SELECT

```text
        SELECT: «покажи мне данные»
   ┌────────────────────────────────────┐
   │  products — 1000 строк (таблица)   │
   │        │                          │
   │        ▼  WHERE   — отбор строк   │  → 219 строк
   │        ▼  SELECT  — отбор колонок  │  → 2 колонки
   │        ▼  ORDER BY — сортировка   │
   │        ▼  LIMIT   — обрезка       │  → 5 строк
   └────────────────────────────────────┘
   результат — новая таблица, база не изменилась
```

Результат `SELECT` — тоже таблица: строки и колонки. Поэтому «запросы можно вкладывать друг в друга» (подзапросы) и «к результату можно применить следующий запрос».

## 2. Порядок выполнения

В тексте запроса части идут в одном порядке, а выполняются в другом:

| Шаг | Часть | Что происходит |
|---|---|---|
| 1 | `FROM` (+ `JOIN`) | берутся таблицы и соединяются |
| 2 | `WHERE` | отбираются строки, для которых условие истинно |
| 3 | `GROUP BY` | строки группируются |
| 4 | `HAVING` | отбираются готовые группы |
| 5 | `SELECT` (+ `DISTINCT`) | вычисляются колонки результата, убираются дубликаты |
| 6 | `ORDER BY` | сортировка |
| 7 | `LIMIT` / `OFFSET` | обрезается число строк |

Отсюда главное правило: **`WHERE` работает со строками исходной таблицы, а `HAVING` — с группами.** И `WHERE` не знает, что будет в `SELECT` — псевдонимы колонок ему недоступны.

Пример запроса со всеми частями:

```sql
SELECT category, COUNT(*) AS cnt, ROUND(AVG(price)) AS avg_price   -- шаг 5
FROM products                                                      -- шаг 1
WHERE price > 500                                                  -- шаг 2: сначала отбор
GROUP BY category                                                  -- шаг 3: потом группировка
HAVING cnt > 150                                                   -- шаг 4: отбор групп
ORDER BY avg_price DESC                                            -- шаг 6
LIMIT 3;                                                           -- шаг 7
```

```text
Электроника | 251 | 16303
Одежда      | 176 |  7144
Посуда      | 177 |  2997
```

Прочитайте результат, глядя на шаги: `WHERE price > 500` отбросил дешёвые товары — у посуды осталось 177 строк вместо 207, и её средняя выросла с 2611 до 2997. «Обувь» (88) и «Спорт» (131) не прошли `HAVING cnt > 150`, а «Канцелярия» — тоже: после `WHERE` в ней осталось меньше 147 строк.

Особенность SQLite: он **разрешает** писать в `WHERE` и `HAVING` псевдонимы из `SELECT` (в примере `HAVING cnt > 150` работает). Это нестандартное расширение: в PostgreSQL и MySQL `HAVING cnt` было бы ошибкой. Для учебного кода лучше привыкать писать выражение целиком: `HAVING COUNT(*) > 150`.

## 3. Полный синтаксис

```sql
SELECT [DISTINCT] колонки
FROM таблица
[JOIN другая_таблица ON условие_связи]
[WHERE условие_для_строк]
[GROUP BY колонки]
[HAVING условие_для_групп]
[ORDER BY колонки [ASC | DESC]]
[LIMIT число [OFFSET пропуск]];
```

Квадратные скобки — «можно не писать». Обязательны только `SELECT` и список колонок. `FROM` тоже почти всегда есть: без него `SELECT` превращается в калькулятор (раздел 4).

## 4. Выбор колонок

```sql
SELECT * FROM products LIMIT 3;                       -- все колонки

SELECT name, price FROM products WHERE id = 394;      -- только нужные

SELECT name, price, price * 2 AS double_price         -- выражение и псевдоним
FROM products
ORDER BY id
LIMIT 2;

SELECT DISTINCT category FROM products;              -- без дубликатов

SELECT 2 + 2 AS answer;                               -- без FROM
```

| Приём | За что отвечает | Пример результата |
|---|---|---|
| `*` | все колонки таблицы | 6 колонок: id, sku, name, category, price, description |
| список колонок | только нужные, в нужном порядке | `Блокнот Kvant KV-871 \| 99` |
| `выражение` | колонка может быть формулой: `price * 2`, `price \|\| ' руб.'` | `10250` |
| `AS псевдоним` | имя колонки в результате | `double_price` |
| `DISTINCT` | убирает одинаковые строки результата | 6 категорий вместо 1000 строк |
| `SELECT` без `FROM` | вычислить выражение | `answer = 4` |

Псевдоним можно писать и без `AS`: `price * 2 double_price`. Со словом понятнее.

`DISTINCT` применяется ко **всей строке**, а не к одной колонке: `SELECT DISTINCT category, price FROM …` уберёт только полностью одинаковые пары.

## 5. WHERE: отбор строк

```sql
-- сравнение: =  <> (не равно)  <  <=  >  >=
SELECT COUNT(*) FROM products WHERE category <> 'Обувь';                    -- 912

-- диапазон: BETWEEN включает обе границы
SELECT COUNT(*) FROM products WHERE price BETWEEN 1000 AND 2000;             -- 134
-- то же самое:
SELECT COUNT(*) FROM products WHERE price >= 1000 AND price <= 2000;         -- 134

-- список значений
SELECT COUNT(*) FROM products WHERE category IN ('Обувь', 'Спорт');          -- 219

-- AND / OR / NOT и скобки
SELECT COUNT(*) FROM products
WHERE category = 'Электроника' AND price < 5000;                              -- 36
SELECT COUNT(*) FROM products WHERE NOT (category = 'Обувь' OR category = 'Спорт');  -- 781

-- шаблон: LIKE, % — любой текст, _ — один символ
SELECT COUNT(*) FROM products WHERE name LIKE 'Кружка%';                     -- 48
SELECT COUNT(*) FROM products WHERE name LIKE '%nordpix%';                   -- 107

-- NULL проверяется только IS / IS NOT
SELECT COUNT(*) FROM products WHERE description IS NULL;                      -- 0
SELECT COUNT(*) FROM products WHERE description IS NOT NULL;                  -- 1000
```

Пояснения:

- **`AND` связывает крепче, чем `OR`.** `a OR b AND c` читается как `a OR (b AND c)`. При смешивании всегда ставьте скобки.
- **`LIKE` не учитывает регистр только у латиницы.** Поэтому `'%nordpix%'` и `'%NordPix%'` дают одно и то же (107 строк), а по-русски регистр важен: `category LIKE '%канцелярия%'` найдёт **0 строк**, нужна `'%анцеляр%'` или точное `'Канцелярия'`.
- **`NULL` — не значение.** Сравнение `price = NULL` никогда не истинно, даже если в колонке `NULL`. Только `IS NULL` / `IS NOT NULL`. В `products` все колонки `NOT NULL`, но `NULL` появится при `LEFT JOIN` — в разделе 13.

## 6. ORDER BY: сортировка

```sql
-- по убыванию цены, у равных — по имени
SELECT id, name, price FROM products
ORDER BY price DESC, name
LIMIT 3;
```

```text
654 | Планшет AeroFax AF-499 | 79525
208 | Планшет Zephyr ZF-529 | 78628
683 | Планшет Voltik VT-998  | 77928
```

- `ASC` — по возрастанию (по умолчанию, можно не писать), `DESC` — по убыванию.
- Колонок в `ORDER BY` может быть несколько: сначала сортируется по первой, при равенстве — по второй.
- Сортировать можно по выражению и по псевдониму: `ORDER BY double_price DESC` работает.
- Без `ORDER BY` порядок строк **не гарантирован**. Если нужен конкретный порядок — пишите `ORDER BY` явно.

Как SQLite сортирует текст — по кодам символов, а не «по алфавиту»:

```sql
SELECT word FROM (SELECT 'Ель' AS word
                  UNION ALL SELECT 'Ёлка'
                  UNION ALL SELECT 'Жук'
                  UNION ALL SELECT 'ель')
ORDER BY word;
```

```text
Ёлка
Ель
Жук
ель
```

Все прописные буквы идут раньше строчных, а «Ё» стоит не между Е и Ж, а особняком. Для учебных запросов по названиям это почти не заметно, но знать полезно.

## 7. LIMIT и OFFSET: обрезка результата

```sql
SELECT id, price FROM products ORDER BY price DESC LIMIT 3;          -- первые 3
SELECT id, price FROM products ORDER BY price DESC LIMIT 3 OFFSET 3; -- пропустить 3, взять 3
```

```text
LIMIT 3            →  79525, 78628, 77928
LIMIT 3 OFFSET 3   →  77489, 76518, 75649
```

- `LIMIT` — сколько строк взять, `OFFSET` — сколько пропустить с начала.
- Вместе с `ORDER BY` это постраничный вывод: страница 1 — `LIMIT 20 OFFSET 0`, страница 2 — `LIMIT 20 OFFSET 20`, страница 3 — `LIMIT 20 OFFSET 40`.
- Есть вторая форма: **`LIMIT пропуск, число`** — сначала идёт пропускаемое число! `LIMIT 3, 2` — это «пропустить 3, взять 2», то же, что `LIMIT 2 OFFSET 3`. Читается неожиданно, поэтому предпочитайте форму с `OFFSET`.
- `OFFSET` без `LIMIT` — синтаксическая ошибка: `near "OFFSET": syntax error`. Если нужно «все, начиная с 901-й», пишите `LIMIT -1 OFFSET 900` или отрицательный лимит.

## 8. Агрегатные функции, GROUP BY, HAVING

Агрегатная функция собирает много строк в одно значение:

| Функция | Что возвращает |
|---|---|
| `COUNT(*)` | число строк |
| `COUNT(колонка)` | число строк, где колонка не `NULL` |
| `SUM(колонка)` | сумму |
| `AVG(колонка)` | среднее (дробное) |
| `MIN(колонка)` / `MAX(колонка)` | минимум / максимум |

```sql
SELECT COUNT(*), SUM(price), ROUND(AVG(price)), MIN(price), MAX(price)
FROM products;
```

```text
1000 | 7670007 | 7670.0 | 79 | 79525
```

`GROUP BY` делит строки на группы и считает агрегат в каждой:

```sql
SELECT category, COUNT(*) AS cnt, MIN(price), MAX(price), ROUND(AVG(price)) AS avg_price
FROM products
GROUP BY category
ORDER BY cnt DESC;
```

| category | cnt | MIN(price) | MAX(price) | avg_price |
|---|---|---|---|---|
| Электроника | 251 | 1463 | 79525 | 16303.0 |
| Посуда | 207 | 154 | 8860 | 2611.0 |
| Одежда | 176 | 517 | 29575 | 7144.0 |
| Канцелярия | 147 | 79 | 8687 | 1850.0 |
| Спорт | 131 | 512 | 7985 | 3385.0 |
| Обувь | 88 | 3076 | 21493 | 12098.0 |

`HAVING` отбирает группы — то же, что `WHERE`, но после группировки:

```sql
SELECT category, COUNT(*) AS cnt
FROM products
GROUP BY category
HAVING COUNT(*) > 150
ORDER BY cnt DESC;
```

```text
Электроника | 251
Посуда      | 207
Одежда      | 176
```

Правила:

1. **В списке колонок с `GROUP BY` можно писать либо колонки группировки, либо агрегаты.** `SELECT category, name, COUNT(*) … GROUP BY category` — чужая колонка `name`: в PostgreSQL это ошибка, а SQLite молча возьмёт `name` из какой-нибудь строки группы. Есть исключение: если рядом одна функция `MAX()` или `MIN()`, SQLite берёт колонки именно из строки с максимумом/минимумом:

   ```sql
   SELECT id, name, MAX(price) FROM products;
   -- 654 | Планшет AeroFax AF-499 | 79525  — строка с максимальной ценой
   ```

   Но лучше не привыкать: в других СУБД это ошибка, а в SQLite без `MAX`/`MIN` результат непредсказуем.

2. **`WHERE` — до группировки, `HAVING` — после.** Отбросить строки по цене — `WHERE`; отбросить категории по числу товаров — `HAVING`.
3. **`AVG` дробное.** Для аккуратного вывода округляйте: `ROUND(AVG(price))`.
4. `COUNT(*)` считает строки, `COUNT(колонка)` — только не-`NULL` значения. Разница появится при `LEFT JOIN` (раздел 13).

## 9. CASE и подзапросы

### CASE: значение по условию

```sql
SELECT name, price,
       CASE
           WHEN price < 1000  THEN 'дешёвый'
           WHEN price < 10000 THEN 'средний'
           ELSE 'дорогой'
       END AS level
FROM products
ORDER BY id
LIMIT 5;
```

`CASE … END` — обычное выражение: проверяет `WHEN` по порядку, возвращает первое подошедшее `THEN`, иначе `ELSE` (без `ELSE` — `NULL`). Его можно использовать и в `GROUP BY` — через подзапрос:

```sql
SELECT level, COUNT(*) AS cnt
FROM (SELECT CASE
                 WHEN price < 1000   THEN 'дешёвый'
                 WHEN price < 10000  THEN 'средний'
                 ELSE 'дорогой'
             END AS level
      FROM products)
GROUP BY level
ORDER BY cnt DESC;
```

Уровни цен по всей таблице: `средний` — 604, `дорогой` — 223, `дешёвый` — 173.

### Подзапросы

**Скалярный** — возвращает одно значение, можно использовать как число:

```sql
SELECT name, price,
       (SELECT ROUND(AVG(price)) FROM products) AS avg_all,
       (SELECT ROUND(AVG(price)) FROM products) - price AS diff
FROM products
ORDER BY id
LIMIT 3;
```

```text
Ботинки AeroFax AF-279 | 4488 | 7670.0 | 3182.0
Рюкзак AeroFax AF-651  | 3055 | 7670.0 | 4615.0
Ручка Voltik VT-640    | 1323 | 7670.0 | 6347.0
```

**Связанный (коррелированный)** — ссылается на строку внешнего запроса. Например, рядом с каждым товаром — средняя цена его категории:

```sql
SELECT p.name, p.price,
       (SELECT ROUND(AVG(p2.price)) FROM products p2
        WHERE p2.category = p.category) AS cat_avg
FROM products p
ORDER BY p.id
LIMIT 3;
```

```text
Ботинки AeroFax AF-279 | 4488 | 12098.0
Рюкзак AeroFax AF-651  | 3055 | 1850.0
Ручка Voltik VT-640    | 1323 | 1850.0
```

Внутренний `SELECT` выполняется для каждой строки внешнего. На 1000 товаров — 1000 раз, поэтому на больших данных медленнее джойна с `GROUP BY`.

**`IN (подзапрос)` и `EXISTS`** — отбор по результату другого запроса: `WHERE id IN (SELECT …)` или `WHERE EXISTS (SELECT 1 FROM …)`. `EXISTS` возвращает истину, если подзапрос нашёл хотя бы одну строку; для отрицания — `NOT IN (…)` и `NOT EXISTS`. Пример на живых данных — в разделе 13.1, когда появится вторая таблица.

## 10. UNION, UNION ALL, EXCEPT, INTERSECT

Соединяют результаты двух запросов «по вертикали»: строки одного над строками другого. Колонки должны совпадать по числу.

```sql
SELECT category FROM products WHERE price > 50000   -- Электроника
UNION
SELECT category FROM products WHERE price < 200;     -- Канцелярия, Посуда
```

```text
Канцелярия
Посуда
Электроника
```

| Оператор | Что делает с дубликатами |
|---|---|
| `UNION` | убирает повторяющиеся строки |
| `UNION ALL` | оставляет все строки как есть |
| `EXCEPT` | строки первого запроса минус строки второго |
| `INTERSECT` | только строки, которые есть в обоих |

`UNION ALL` быстрее `UNION`: тому приходится сверять строки, этому — нет. Пример из файла `insert_1000_products.md`: счётчик `SELECT 1 UNION ALL SELECT n + 1 …` — там дубликатов быть не может, поэтому `ALL`.

## 11. Оконные функции

Оконная функция считает агрегат, но **не сворачивает строки в группы**, а приписывает результат каждой строке. Нужны SQLite 3.25+.

```sql
SELECT category, name, price,
       ROW_NUMBER() OVER (PARTITION BY category ORDER BY price DESC) AS rn
FROM products
ORDER BY category, rn
LIMIT 4;
```

```text
Канцелярия | Рюкзак Voltik VT-975  | 8687 | 1
Канцелярия | Рюкзак Lumex LX-801    | 8664 | 2
Канцелярия | Рюкзак Lumex LX-145    | 8144 | 3
Канцелярия | Рюкзак NordPix NP-222  | 8058 | 4
```

- `OVER (…)` — «окно»: правило, как разбить строки и в каком порядке идти.
- `PARTITION BY category` — нумерация отдельная внутри каждой категории.
- `ROW_NUMBER()` — номер строки по порядку.

Классическое применение — «топ-N в каждой группе». `WHERE rn <= 3` в основном запросе написать нельзя (номер ещё не вычислен), поэтому запрос оборачивают в подзапрос:

```sql
SELECT category, name, price
FROM (SELECT category, name, price,
             ROW_NUMBER() OVER (PARTITION BY category ORDER BY price DESC) AS rn
      FROM products)
WHERE rn <= 3
ORDER BY category, rn;
```

18 строк — по 3 самых дорогих товара в каждой из 6 категорий.

## 12. Вторая таблица со связью: orders

Пока в базе одна таблица и соединять нечего. Джойны показывают силу на **связанных таблицах**. Создадим таблицу заказов: каждый заказ ссылается на один товар, у товара может быть много заказов. Это связь **«один ко многим»**:

```text
products                          orders
(товары)                          (заказы)
id 1 ─┬─ product_id 1   (заказ товара 1)
      ├─ product_id 1   (ещё заказ товара 1)
      ├─ product_id 1   (и ещё)
id 2 ─┬─ product_id 2
      └─ product_id 2
id 3 ─── (заказов нет)
```

### 12.1. CREATE TABLE с внешним ключом

```sql
PRAGMA foreign_keys = ON;

CREATE TABLE orders (
    id INTEGER PRIMARY KEY,
    product_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    order_date TEXT NOT NULL,
    CONSTRAINT orders_products_FK FOREIGN KEY (product_id)
        REFERENCES products(id) ON DELETE RESTRICT ON UPDATE CASCADE
);
```

| Часть | За что отвечает |
|---|---|
| `id INTEGER PRIMARY KEY` | номер заказа, заполняется сам |
| `product_id INTEGER NOT NULL` | **внешний ключ** — какой товар заказан |
| `quantity`, `order_date` | сколько штук и когда |
| `CONSTRAINT имя FOREIGN KEY (product_id)` | объявляет связь: колонка `product_id` |
| `REFERENCES products(id)` | ссылается на колонку `id` таблицы `products` |
| `ON DELETE RESTRICT` | запрет: нельзя удалить товар, на который есть заказы |
| `ON UPDATE CASCADE` | если у товара изменится `id`, заказы обновятся за ним |
| `PRAGMA foreign_keys = ON` | включает проверку внешних ключей — см. ниже |

Имя ограничения (`orders_products_FK`) — любое понятное; такой стиль (`таблица_таблица_FK`) уже использовался в вашей работе VPc03.

### 12.2. Ловушка: внешние ключи по умолчанию ВЫКЛЮЧЕНЫ

В SQLite — в отличие от других СУБД — проверка внешних ключей **выключена при каждом новом подключении**. Проверить:

```sql
PRAGMA foreign_keys;        -- 0 = выключены, 1 = включены
```

Включаются командой `PRAGMA foreign_keys = ON;` — и только для текущего подключения. Порядок действий при работе: подключились → включили → работаете.

Что происходит без неё:

```sql
PRAGMA foreign_keys = OFF;

INSERT INTO orders (product_id, quantity, order_date)
VALUES (12345, 1, '2026-12-08');          -- товара 12345 нет, но строка вставилась

PRAGMA foreign_key_check;                 -- находит нарушение
-- orders | 1 | products | 0

DELETE FROM orders WHERE product_id = 12345;   -- уберём мусор
PRAGMA foreign_keys = ON;
```

- `PRAGMA foreign_keys = ON/OFF` пишется до или вне транзакций.
- `PRAGMA foreign_key_check` проверяет всю базу: пока все связи честные, она возвращает пустой результат.
- С включённой проверкой та же вставка закончится ошибкой: `FOREIGN KEY constraint failed`, и строка не вставится.

### 12.3. Заполнение заказов

300 случайных заказов: какой товар (случайный `id` от 1 до 1000), сколько штук (1–5) и когда (за последние 90 дней):

```sql
WITH RECURSIVE nums(n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 300
)
INSERT INTO orders (product_id, quantity, order_date)
SELECT ABS(random() % 1000) + 1,
       1 + ABS(random() % 5),
       date('now', '-' || ABS(random() % 90) || ' days')
FROM nums;
```

Это тот же приём, что в `insert_1000_products.md`: рекурсивный счётчик `nums` даёт 300 строк, а выражения в списке `SELECT` вычисляются по одному разу на строку. `MATERIALIZED` здесь не нужен: случайные значения не участвуют в условиях `JOIN`.

Скрипт рассчитан на товары с `id` от 1 до 1000. Если вы удаляли строки из `products`, вставка может упереться в `FOREIGN KEY constraint failed`.

Проверка:

```sql
SELECT COUNT(*), MIN(order_date), MAX(order_date) FROM orders;
-- напр., 300 | 2026-09-10 | 2026-12-08

PRAGMA foreign_key_check;      -- пусто: все ссылки честные
```

### 12.4. Связь в действии: RESTRICT

```sql
DELETE FROM products
WHERE id = (SELECT product_id FROM orders LIMIT 1);   -- любой товар, у которого есть заказы
-- FOREIGN KEY constraint failed
```

`ON DELETE RESTRICT` не дал удалить товар, на который смотрят заказы. Сначала пришлось бы удалить или перенести его заказы. Товар **без** заказов удаляется свободно.

Итого в базе: одна строка `products` может быть связана со многими строками `orders` — а каждая строка `orders` ссылается ровно на один товар.

## 13. JOIN: соединение таблиц

Джойн соединяет строки двух таблиц по условию связи. Наша связь: `orders.product_id = products.id`. Чтобы не писать полные имена, таблицам дают короткие псевдонимы: `products p`, `orders o`.

### 13.1. INNER JOIN — только совпадения

```sql
SELECT o.id, p.name, o.quantity, o.order_date
FROM orders o
JOIN products p ON p.id = o.product_id
ORDER BY o.id
LIMIT 3;
```

```text
1 | Наушники Voltik VT-686  | 1 | 2026-10-26
2 | Рюкзак Zephyr ZF-609    | 4 | 2026-09-19
3 | Джинсы Kvant KV-341     | 2 | 2026-09-26
```

Разбор:

- `FROM orders o` — основная таблица и её псевдоним.
- `JOIN products p ON p.id = o.product_id` — присоединяемая таблица и условие: «у заказа `product_id` равен `id` товара».
- Строки без пары выбрасываются: заказ всегда имеет товар, а вот товары без заказов в результат не попадут.

`INNER JOIN` — то же самое, что `JOIN` (слово `INNER` можно опустить). Так как каждый заказ ссылается на существующий товар (за этим следит внешний ключ), строк в результате ровно столько, сколько заказов: 300.

Найти те же «товары, у которых есть заказы» можно и без джойна — подзапросами из раздела 9:

```sql
SELECT COUNT(*) FROM products WHERE id IN (SELECT product_id FROM orders);      -- напр., 258

SELECT COUNT(*) FROM products p
WHERE EXISTS (SELECT 1 FROM orders o WHERE o.product_id = p.id);                 -- столько же
```

И коррелированный подзапрос из раздела 9 — счётчик заказов у каждого товара:

```sql
SELECT p.name,
       (SELECT COUNT(*) FROM orders o WHERE o.product_id = p.id) AS cnt
FROM products p
ORDER BY p.id
LIMIT 5;
```

```text
Ботинки AeroFax AF-279 | 1
Рюкзак AeroFax AF-651  | 1
Ручка Voltik VT-640    | 0
Мяч Orbita OR-397     | 0
Нож Voltik VT-998      | 0
```

### 13.2. LEFT JOIN — все строки слева

```sql
SELECT p.name, o.id AS order_id
FROM products p
LEFT JOIN orders o ON o.product_id = p.id
ORDER BY p.id
LIMIT 3;
```

`LEFT JOIN` сохраняет **все** строки левой таблицы. Если пары справа нет, колонки правой таблицы заполняются `NULL`:

```text
name                 | order_id
Ботинки AeroFax AF-279 | 261
Рюкзак AeroFax AF-651  | 190
Ручка Voltik VT-640    | NULL
```

У первых двух товаров по одному заказу, а у «Ручки» заказов нет — но её строка не выброшена: в колонке `order_id` стоит `NULL`. Подсчёт: у нас 742 товара без заказов и 300 заказов, значит `LEFT JOIN` вернёт 300 + 742 = **1042 строки** (у каждого заказа — своя строка, а «одинокому» товару — одна строка с `NULL`).

Здесь же видно различие `COUNT`:

```sql
SELECT COUNT(p.id), COUNT(o.id)
FROM products p
LEFT JOIN orders o ON o.product_id = p.id;
-- 1042 | 300
```

`COUNT(p.id)` посчитал все строки (у товара `id` всегда есть), а `COUNT(o.id)` — только строки, где `o.id` не `NULL`. Так `COUNT(колонка)` отличается от `COUNT(*)`.

**Анти-джойн:** строки слева, которым не нашлось пары, ищут условием `IS NULL` на колонку правой таблицы:

```sql
-- товары, на которые не было ни одного заказа
SELECT p.id, p.name
FROM products p
LEFT JOIN orders o ON o.product_id = p.id
WHERE o.id IS NULL
ORDER BY p.id
LIMIT 5;
```

Тот же результат дают `NOT EXISTS` и `EXCEPT` (раздел 14.4) — и все три способа должны дать одно число: 742.

**Ловушка с условием на правую таблицу.** Условие на правую таблицу в `WHERE` ломает свойство «взять всех слева»:

```sql
SELECT COUNT(*) FROM products p
LEFT JOIN orders o ON o.product_id = p.id
WHERE o.quantity > 3;                       -- 110
SELECT COUNT(*) FROM products p
JOIN orders o ON o.product_id = p.id
WHERE o.quantity > 3;                       -- тоже 110: LEFT превратился в INNER
```

Строки-`NULL` не проходят `WHERE o.quantity > 3` (`NULL > 3` — не истинно) и выбрасываются — `LEFT JOIN` становится обычным. Если нужны все товары слева, условие на правую таблицу пишут в `ON`, а не в `WHERE`:

```sql
SELECT COUNT(*) FROM products p
LEFT JOIN orders o ON o.product_id = p.id AND o.quantity > 3;   -- 1002: NULL-строки сохранены
```

Условия на **левую** таблицу, наоборот, работают одинаково в `WHERE` и `ON` — их пишите в `WHERE`, где они привычнее.

### 13.3. RIGHT, FULL OUTER, CROSS

| Вид | Что возвращает | В нашей паре таблиц |
|---|---|---|
| `INNER JOIN` | только совпавшие пары | 300 |
| `LEFT JOIN` | все слева + совпадения справа | 1042 |
| `RIGHT JOIN` | все справа + совпадения слева | 1042 |
| `FULL OUTER JOIN` | все с обеих сторон | 1042 |
| `CROSS JOIN` | все пары строк — перекрёстное произведение | 300 000 |

`RIGHT JOIN` и `FULL OUTER JOIN` появились в SQLite 3.39. `RIGHT JOIN` с `products` справа даёт те же 1042 строки, что `LEFT JOIN` с `products` слева: разница между `LEFT` и `RIGHT` только в том, какая таблица «главная». `FULL OUTER JOIN` — объединение обоих, но добавлять в нашей базе нечего: заказов без товара не существует (за этим следит внешний ключ), а «товары без заказов» уже есть с левой стороны. Синтаксис тот же:

```sql
SELECT COUNT(*) FROM orders o
RIGHT JOIN products p ON p.id = o.product_id;      -- 1042: то же, что LEFT JOIN products → orders
```

`CROSS JOIN` соединяет **каждую** строку слева с **каждой** справа: 1000 × 300 = 300 000 строк. Нужен редко; без него обходятся, когда нужно получить все комбинации.

### 13.4. Опасные сокращения: NATURAL JOIN и USING

- **`USING (колонка)`** — короткая запись `ON`, когда колонка называется одинаково в обеих таблицах: `… JOIN orders USING (product_id)`. У нас колонки называются по-разному (`products.id` и `orders.product_id`), поэтому `USING (product_id)` выдаёт ошибку: `cannot join using column product_id - column not present in both tables`. Пишем полное условие `ON`.
- **`NATURAL JOIN`** соединяет автоматически по всем одноимённым колонкам — без вашего разрешения. В `products` и `orders` одинаково называется `id`, и `NATURAL JOIN` молча соединит **номер заказа с номером товара** — получится бессмыслица из 300 строк. В документации SQLite прямо написано: избегайте `NATURAL JOIN`. Никогда не используйте его «для краткости».

### 13.5. JOIN без ON — тихое переполнение

```sql
SELECT COUNT(*) FROM products JOIN orders;     -- 300 000 (!)
```

Ошибки нет: `JOIN` без условия ведёт себя как `CROSS JOIN`. Так теряются самые дорогие ошибки — запрос выполняется, а строки дублируются кратно. Если в результате подозрительно много строк — первым делом проверьте `ON`.

### 13.6. Неоднозначные колонки и имена с точками

В обеих таблицах есть колонка `id`. Обращение без указания таблицы вызовет ошибку `ambiguous column name: id`:

```sql
SELECT id FROM products p JOIN orders o ON p.id = o.product_id LIMIT 1;
-- ambiguous column name: id
```

Правильно — уточнять таблицу через точку: `p.id`, `o.id`, `o.product_id`. В колонку можно вывести обе: `SELECT p.id AS product_id_num, o.id AS order_id …`.

### 13.7. Итоговая схема видов джойнов

```text
             таблица A         таблица B
                │                  │
   INNER        │ ─── совпадения ──│
   LEFT         │█████ ────────────│      все A, у B — NULL, если пары нет
   RIGHT        │──────────────█████      все B, у A — NULL, если пары нет
   FULL OUTER   │█████ ───────────█████   все A и все B, NULL с обеих сторон
   CROSS        │××××× ─────────────×××××  все пары строк
```

В подавляющем большинстве учебных и рабочих задач хватает `INNER` (совпадения) и `LEFT` (все строки главной таблицы).

## 14. Джойны и агрегаты вместе

Здесь и дальше числа по заказам — из моего запуска; у вас будут другие, но ход решения тот же.

### 14.1. Выручка по категориям

```sql
SELECT p.category,
       COUNT(*) AS orders_cnt,
       SUM(o.quantity) AS items,
       SUM(p.price * o.quantity) AS revenue
FROM orders o
JOIN products p ON p.id = o.product_id
GROUP BY p.category
ORDER BY revenue DESC;
```

| category | orders_cnt | items | revenue |
|---|---|---|---|
| Электроника | 75 | 229 | 3343631 |
| Одежда | 52 | 158 | 1323497 |
| Обувь | 24 | 72 | 900884 |
| Посуда | 69 | 196 | 434805 |
| Спорт | 45 | 119 | 433732 |
| Канцелярия | 35 | 114 | 209287 |

`JOIN` собирает каждую строку заказа с её товаром, `SUM(p.price * o.quantity)` — сумма «цена × количество» по всем заказам категории.

### 14.2. Топ-5 товаров по выручке

```sql
SELECT p.id, p.name, COUNT(*) AS cnt,
       SUM(o.quantity) AS items,
       SUM(p.price * o.quantity) AS revenue
FROM orders o
JOIN products p ON p.id = o.product_id
GROUP BY p.id
ORDER BY revenue DESC
LIMIT 5;
```

```text
612 | Планшет Voltik VT-138    | 1 |  5 | 357075
925 | Планшет AeroFax AF-303   | 1 |  5 | 299200
 10 | Планшет Voltik VT-993    | 1 |  5 | 250770
326 | Ботинки TechnoMyr TM-901 | 4 | 15 | 237705
825 | Куртка Zephyr ZF-586     | 2 |  6 | 174894
```

В вершине — планшеты: они самые дорогие, и даже один заказ даёт большую выручку. «Ботинки» пробились объёмом: 4 заказа на 15 штук.

### 14.3. Заказы за период

```sql
SELECT COUNT(*) FROM orders
WHERE order_date >= date('now', '-30 days');     -- напр., 102 из 300
```

`date('now', '-30 days')` — функция даты SQLite: текущая дата минус 30 дней. Даты в таблице хранятся строками `YYYY-MM-DD`, и такое сравнение строк корректно, потому что формат фиксированный.

### 14.4. Четыре способа найти товары без заказов

```sql
-- 1. Анти-джойн
SELECT COUNT(*) FROM products p
LEFT JOIN orders o ON o.product_id = p.id
WHERE o.id IS NULL;                                       -- 742

-- 2. NOT EXISTS
SELECT COUNT(*) FROM products p
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.product_id = p.id);  -- 742

-- 3. NOT IN
SELECT COUNT(*) FROM products
WHERE id NOT IN (SELECT product_id FROM orders);          -- 742

-- 4. EXCEPT
SELECT COUNT(*) FROM (
    SELECT id FROM products
    EXCEPT
    SELECT product_id FROM orders);                       -- 742
```

Все четыре дали одно число. Выбор на практике:

- `NOT EXISTS` — самый безопасный: не ломается на `NULL` и читается ясно.
- `NOT IN` — короткий, но опасен: если подзапрос вернёт хотя бы один `NULL`, условие перестаёт отбирать строки. У нас `product_id NOT NULL`, поэтому всё сошлось.
- Анти-джойн — классика для «найти, у кого нет пары».
- `EXCEPT` — самый буквальный: «минус».

## 15. Частые ошибки

| Ошибка или симптом | Что происходит | Как правильно |
|---|---|---|
| `ORDER BY pricee` | `no such column: pricee` | проверьте имя колонки |
| `OFFSET 900` без `LIMIT` | `near "OFFSET": syntax error` | `LIMIT -1 OFFSET 900` |
| `LIMIT 3, 2` — ждали 3 строки | это «пропустить 3, взять 2» | форма `LIMIT число OFFSET пропуск` |
| `WHERE category LIKE '%канцелярия%'` | 0 строк: `LIKE` не учитывает регистр кириллицы | `'%анцеляр%'` или точное `'Канцелярия'` |
| `WHERE price = NULL` | 0 строк всегда | `IS NULL` |
| `AVG` без округления | `7670.498…` | `ROUND(AVG(price))` |
| `SELECT category, name … GROUP BY category` | SQLite молча вернёт `name` из случайной строки | в списке — только колонки группировки и агрегаты |
| `JOIN` без `ON` | 300 000 строк вместо 300, без ошибки | всегда пишите условие связи |
| `SELECT id … JOIN` | `ambiguous column name: id` | уточняйте: `p.id`, `o.id` |
| `NATURAL JOIN` | соединил по общей колонке `id` — бессмыслица | никогда; `ON` или `USING` |
| Опечатка в `ON` | `no such column: products.ids` | проверяйте имена в условии связи |
| Внешний ключ «не работает» | вставился `product_id` несуществующего товара | `PRAGMA foreign_keys = ON;` на каждом подключении |
| Условие на правую таблицу в `WHERE` при `LEFT JOIN` | `LEFT` превратился в `INNER` | условие правой таблицы — в `ON` |
| В DBeaver таблица пустая или «старая» | редактор не обновился | обновите (F5) |

## 16. Справочник: конструкции и функции из инструкции

| Конструкция или функция | За что отвечает | Пример | Результат |
|---|---|---|---|
| `SELECT … FROM …` | какие колонки из какой таблицы | | |
| `DISTINCT` | убрать одинаковые строки | `SELECT DISTINCT category FROM products` | 6 строк |
| `AS` | псевдоним колонки или таблицы | `price * 2 AS double_price`, `products p` | |
| `WHERE` | отбор строк | `price BETWEEN 1000 AND 5000` | 365 строк |
| `AND`, `OR`, `NOT` | комбинации условий, `AND` крепче `OR` | | |
| `BETWEEN a AND b` | диапазон, границы включаются | | |
| `IN (…)` | равно хотя бы одному из списка | `category IN ('Обувь', 'Спорт')` | 219 |
| `LIKE` | шаблон: `%` — любой текст, `_` — один символ | `name LIKE 'Кружка%'` | 48 |
| `IS NULL` / `IS NOT NULL` | проверка на `NULL` | | |
| `ORDER BY` | сортировка: `ASC` (по умолчанию), `DESC` | | |
| `LIMIT` / `OFFSET` | взять N строк / пропустить N | `LIMIT 20 OFFSET 20` | страница 2 |
| `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | агрегаты по многим строкам | | |
| `GROUP BY` | разбить строки на группы | | |
| `HAVING` | отбор групп (после `GROUP BY`) | `HAVING COUNT(*) > 150` | 3 категории |
| `CASE WHEN … THEN … ELSE … END` | значение по условию | | |
| `(SELECT …)` | скалярный подзапрос | `(SELECT ROUND(AVG(price)) FROM products)` | `7670.0` |
| `EXISTS` / `NOT EXISTS` | «есть ли строки в подзапросе» | | |
| `UNION` / `UNION ALL` | объединение результатов, без дубликатов / с дубликатами | | |
| `EXCEPT` / `INTERSECT` | разность / пересечение результатов | | |
| `ROW_NUMBER() OVER (PARTITION BY … ORDER BY …)` | номер строки внутри окна (3.25+) | топ-N в группе | |
| `JOIN … ON` | соединение по условию | `JOIN products p ON p.id = o.product_id` | |
| `LEFT JOIN` | все строки левой таблицы | | 1035 |
| `RIGHT JOIN`, `FULL OUTER JOIN` | все справа / все с обеих сторон (3.39+) | | |
| `CROSS JOIN` | все пары строк | | 300 000 |
| `CONSTRAINT … FOREIGN KEY … REFERENCES` | объявление внешнего ключа | | |
| `PRAGMA foreign_keys` | вкл/выкл проверку связей (по умолчанию выкл.) | `PRAGMA foreign_keys = ON` | |
| `PRAGMA foreign_key_check` | найти нарушения связей в базе | | |
| `date('now', '-30 days')` | дата минус N дней | | `2026-11-08` |

## 17. Задания

Числа в скобках — ожидаемый результат на исходных данных (по заказам — сколько строк должен вернуть запрос, точные числа у вас свои).

1. Выведите 5 самых дорогих товаров электроники: название и цену. (5 строк; максимум — 79525)
2. Сколько товаров и по какой средней цене в каждой категории — но только там, где товаров больше 150. (3 категории)
3. Посчитайте товары с ценой от 1000 до 5000 включительно. (365)
4. Выведите топ-3 товара по выручке из заказов — с суммой выручки. (3 строки)
5. Найдите товары без заказов двумя способами (анти-джойн и `NOT EXISTS`) и убедитесь, что числа совпали.
6. Выведите по 3 самых дорогих товара каждой категории, с номером строки через оконную функцию. (18 строк)
7. Одним запросом соберите список категорий, в которых есть товары дороже 50 000 **или** дешевле 200, без повторов — через `UNION`. (3 категории)

## Что проверено

- Все SQL-блоки этого файла выполнены на копии базы `learning.db` в памяти (SQLite 3.53.4): сначала на одной таблице `products`, затем — с созданной и заполненной таблицей `orders`. Блоки выполнялись в том порядке, в каком они идут в файле.
- Числа по товарам совпадут с вашими, пока `products` не менялся. Числа по заказам случайные: все они взяты из **одного** прогона скрипта заполнения, а проверялось другое — что каждый запрос выполняется и равенства сходятся (четыре способа анти-джойна дали одно число, `COUNT(o.id)` в `LEFT JOIN` равен числу заказов, `INNER JOIN` возвращает ровно по строке на заказ). При повторном заполнении `orders` числа будут другими.
- Заполнение заказов проверено 15 прогонами: каждый раз ровно 300 строк, `PRAGMA foreign_key_check` пуст.
- Поведение `RIGHT JOIN`, `FULL OUTER JOIN`, `NATURAL JOIN`, `USING` и `JOIN` без `ON` проверено на этой версии; данные о версиях (3.39 для RIGHT/FULL, 3.25 для оконных функций) — из официальных примечаний к релизам SQLite.
- Сам файл `learning.db` при подготовке инструкции не изменялся: таблицу `orders` вы создаёте у себя скриптом из раздела 12.
- Поведение DBeaver (настройка внешних ключей в подключении) не проверялось; проверить состояние можно запросом `PRAGMA foreign_keys;`.
