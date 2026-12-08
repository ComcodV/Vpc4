INSERT INTO Orders (Product_ID, Quantity, Order_Date)
VALUES ((SELECT id FROM products WHERE sku = 'ART-1001-A1B2C3'), 2, date('now'));

INSERT INTO products (id, sku, name, category, price, description)
VALUES (1002, 'TEST-0001', 'TEST товар', 'Тест', 1, 'Тестовая запись для практики DELETE');

INSERT INTO Orders (Product_ID, Quantity, Order_Date)
SELECT id, 2, date('now')
FROM products
WHERE category = 'Обувь';

SELECT COUNT(*) FROM products WHERE category = 'Посуда';   

UPDATE products
SET price = CAST(ROUND(price * 0.9) AS INTEGER)
WHERE category = 'Посуда';

UPDATE products
SET price = 2490
WHERE sku = 'ART-1001-A1B2C3';


SELECT COUNT(*) FROM products
WHERE category = 'Электроника' AND price < 5000;            

UPDATE products
SET price = CAST(ROUND(price * 1.05) AS INTEGER)
WHERE category = 'Электроника' AND price < 5000;

SELECT id, sku, name FROM products WHERE sku LIKE 'TEST-%';   

DELETE FROM products
WHERE sku LIKE 'TEST-%';

SELECT changes();                                             
SELECT COUNT(*) FROM products; 

