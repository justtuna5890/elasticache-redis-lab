DROP TABLE IF EXISTS products;
CREATE TABLE products (
    id       SERIAL PRIMARY KEY,
    name     TEXT NOT NULL,
    category TEXT NOT NULL,
    price    NUMERIC(10,2) NOT NULL
);
INSERT INTO products (name, category, price)
SELECT 'product-' || i, 'category-' || (i % 20), round((random() * 1000)::numeric, 2)
FROM generate_series(1, 300000) AS i;
ANALYZE products;
