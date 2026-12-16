-- ============================================================
-- SQL JOIN PRACTICE: relational sales dataset
-- Covers: INNER / LEFT / RIGHT / FULL OUTER JOIN, duplicate rows
--         caused by JOINs (and fixes), self-joins, table aliases
-- Dialect: SQLite 3.39+ (RIGHT and FULL JOIN need 3.39 or newer)
-- ============================================================

-- ---------- SETUP: tables and sample data ----------
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS city_regions;
DROP TABLE IF EXISTS employees;

CREATE TABLE customers (
    customer_id   INTEGER PRIMARY KEY,
    customer_name TEXT,
    city          TEXT
);
CREATE TABLE orders (
    order_id     INTEGER PRIMARY KEY,
    customer_id  INTEGER,          -- no foreign key, so orphan orders are possible
    order_date   TEXT,
    status       TEXT,
    shipping_fee REAL
);
CREATE TABLE products (
    product_id   INTEGER PRIMARY KEY,
    product_name TEXT,
    category     TEXT,
    unit_price   REAL
);
CREATE TABLE order_items (
    item_id    INTEGER PRIMARY KEY,
    order_id   INTEGER,
    product_id INTEGER,
    quantity   INTEGER
);
-- Lookup table with a deliberate data-quality problem: Bengaluru appears twice
CREATE TABLE city_regions (
    city   TEXT,
    region TEXT
);
CREATE TABLE employees (
    emp_id     INTEGER PRIMARY KEY,
    emp_name   TEXT,
    manager_id INTEGER,            -- points to emp_id in the same table
    department TEXT,
    salary     REAL,
    city       TEXT
);

INSERT INTO customers VALUES
(1,'Aarav Sharma','Bengaluru'),
(2,'Meera Iyer','Chennai'),
(3,'Karan Mehta','Mumbai'),
(4,'Ananya Rao','Bengaluru'),
(5,'Rohit Verma','Delhi'),
(6,'Priya Nair','Hyderabad'),
(7,'Sneha Kulkarni','Pune'),       -- has no orders
(8,'Divya Menon','Bengaluru');     -- has no orders

INSERT INTO orders VALUES
(101,1 ,'2026-01-05','Completed',50),
(102,1 ,'2026-02-15','Completed',0),
(103,2 ,'2026-01-09','Completed',50),
(104,3 ,'2026-01-14','Pending'  ,50),
(105,4 ,'2026-03-12','Completed',0),
(106,5 ,'2026-01-27','Cancelled',50),
(107,6 ,'2026-02-02','Completed',50),
(108,3 ,'2026-03-08','Completed',0),
(109,99,'2026-03-20','Pending'  ,50);   -- orphan: customer 99 does not exist

INSERT INTO products VALUES
(1,'Smartphone'   ,'Electronics',24999),
(2,'Headphones'   ,'Electronics',1999),
(3,'Laptop'       ,'Electronics',55000),
(4,'Office Chair' ,'Furniture'  ,6500),
(5,'Notebook Pack','Stationery' ,150),
(6,'Gel Pens'     ,'Stationery' ,40);

INSERT INTO order_items VALUES
(1 ,101,1,1),(2 ,101,2,2),(3 ,102,2,1),(4 ,103,4,2),(5 ,104,3,1),
(6 ,105,3,1),(7 ,105,1,1),(8 ,106,1,1),(9 ,107,4,1),(10,107,5,3),
(11,108,1,1),(12,108,2,2),(13,108,5,4),(14,109,2,1);

INSERT INTO city_regions VALUES
('Bengaluru','South'),
('Bengaluru','Karnataka'),          -- duplicate city
('Chennai','South'),
('Mumbai','West'),
('Delhi','North'),
('Hyderabad','South'),
('Pune','West');

INSERT INTO employees VALUES
(1,'Rajesh Kumar',NULL,'Management',150000,'Bengaluru'),
(2,'Sunita Rao'  ,1   ,'Engineering',90000 ,'Bengaluru'),
(3,'Amit Shah'   ,1   ,'Sales'      ,85000 ,'Mumbai'),
(4,'Neha Gupta'  ,2   ,'Engineering',95000 ,'Bengaluru'),
(5,'Vikram Das'  ,2   ,'Engineering',70000 ,'Bengaluru'),
(6,'Pooja Nair'  ,3   ,'Sales'      ,60000 ,'Mumbai'),
(7,'Kiran Patel' ,3   ,'Sales'      ,88000 ,'Mumbai'),
(8,'Isha Reddy'  ,4   ,'Engineering',65000 ,'Hyderabad');

-- ---------- QUERIES ----------

-- ===== PART A: THE FOUR JOIN TYPES =====

-- J1 INNER JOIN: only customers who have orders (matches on both sides)
SELECT c.customer_id, c.customer_name, o.order_id, o.order_date, o.status
FROM customers AS c
INNER JOIN orders AS o ON o.customer_id = c.customer_id
ORDER BY c.customer_id, o.order_id;

-- J2 LEFT JOIN: every customer, with NULLs where there is no order
SELECT c.customer_id, c.customer_name, o.order_id, o.status
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.customer_id
ORDER BY c.customer_id, o.order_id;

-- J2b LEFT JOIN + IS NULL (anti-join): customers who never ordered
SELECT c.customer_id, c.customer_name, c.city
FROM customers AS c
LEFT JOIN orders AS o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- J3 RIGHT JOIN: every order, even when the customer is missing (orphan order 109)
SELECT o.order_id, o.customer_id, c.customer_name, o.status
FROM customers AS c
RIGHT JOIN orders AS o ON o.customer_id = c.customer_id
ORDER BY o.order_id;

-- J4 FULL OUTER JOIN: everything from both sides, matched where possible
-- Older SQLite or MySQL: use LEFT JOIN UNION ALL (orders LEFT JOIN customers WHERE customer_id IS NULL)
SELECT c.customer_id, c.customer_name, o.order_id, o.customer_id AS order_customer_id, o.status
FROM customers AS c
FULL OUTER JOIN orders AS o ON o.customer_id = c.customer_id
ORDER BY c.customer_id, o.order_id;

-- ===== PART B: DUPLICATE ROWS CAUSED BY JOINS =====

-- D1 PROBLEM: 8 customers, but the join returns more rows (Bengaluru customers are repeated)
SELECT c.customer_id, c.customer_name, c.city, r.region
FROM customers AS c
JOIN city_regions AS r ON r.city = c.city
ORDER BY c.customer_id;

-- D2 DIAGNOSE: find join keys that are not unique in the lookup table
SELECT city, COUNT(*) AS entries
FROM city_regions
GROUP BY city
HAVING COUNT(*) > 1;

-- D3 FIX 1: de-duplicate the lookup table BEFORE joining (keeps the region column)
SELECT c.customer_id, c.customer_name, c.city, r.region
FROM customers AS c
JOIN (SELECT city, MIN(region) AS region
      FROM city_regions
      GROUP BY city) AS r ON r.city = c.city
ORDER BY c.customer_id;

-- D3b FIX 2: DISTINCT, when the extra column is not needed
SELECT DISTINCT c.customer_id, c.customer_name, c.city
FROM customers AS c
JOIN city_regions AS r ON r.city = c.city
ORDER BY c.customer_id;

-- Permanent fix (run only if you want to change the data):
-- DELETE FROM city_regions WHERE rowid NOT IN (SELECT MIN(rowid) FROM city_regions GROUP BY city);
-- CREATE UNIQUE INDEX idx_city_regions_city ON city_regions(city);

-- D4 PROBLEM (fan-out): joining orders to order_items repeats each order once per item
-- rows_returned is bigger than real_orders, and shipping_inflated double counts
SELECT c.customer_name,
       COUNT(*)                  AS rows_returned,
       COUNT(DISTINCT o.order_id) AS real_orders,
       SUM(o.shipping_fee)       AS shipping_inflated
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_items AS oi ON oi.order_id = o.order_id
GROUP BY c.customer_id, c.customer_name
ORDER BY c.customer_id;

-- D5 FIX: summarise the "many" side first, so every table is joined at order level
WITH item_totals AS (
    SELECT order_id, SUM(quantity) AS units
    FROM order_items
    GROUP BY order_id
)
SELECT c.customer_name,
       COUNT(o.order_id)  AS orders,
       SUM(o.shipping_fee) AS shipping,
       SUM(it.units)      AS units
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN item_totals AS it ON it.order_id = o.order_id
GROUP BY c.customer_id, c.customer_name
ORDER BY c.customer_id;

-- ===== PART C: SELF-JOINS =====

-- S1 Employee and their manager (LEFT JOIN keeps the CEO, who has no manager)
SELECT e.emp_name AS employee, m.emp_name AS manager
FROM employees AS e
LEFT JOIN employees AS m ON m.emp_id = e.manager_id
ORDER BY e.emp_id;

-- S2 Employees who earn more than their own manager
SELECT e.emp_name AS employee, e.salary,
       m.emp_name AS manager, m.salary AS manager_salary
FROM employees AS e
JOIN employees AS m ON m.emp_id = e.manager_id
WHERE e.salary > m.salary;

-- S3 Pairs of colleagues in the same department
-- a.emp_id < b.emp_id stops self-pairs and mirrored duplicates (A,B and B,A)
-- Without it the same join returns 26 rows, with a.emp_id <> b.emp_id it returns 18
SELECT a.emp_name AS employee_1, b.emp_name AS employee_2, a.department
FROM employees AS a
JOIN employees AS b ON b.department = a.department AND a.emp_id < b.emp_id
ORDER BY a.department, a.emp_id, b.emp_id;

-- S4 Pairs of customers who live in the same city
SELECT a.customer_name AS customer_1, b.customer_name AS customer_2, a.city
FROM customers AS a
JOIN customers AS b ON b.city = a.city AND a.customer_id < b.customer_id
ORDER BY a.city, a.customer_id;

-- ===== PART D: ALIASES IN A MULTI-TABLE JOIN =====

-- A1 Revenue per customer: table aliases (c, o, oi, p) and column aliases (AS)
-- Revenue uses item-level columns, so it is safe to sum after the item join
SELECT c.customer_name AS customer,
       COUNT(DISTINCT o.order_id)      AS orders,
       SUM(oi.quantity * p.unit_price) AS revenue
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_items AS oi ON oi.order_id = o.order_id
JOIN products AS p ON p.product_id = oi.product_id
WHERE o.status = 'Completed'
GROUP BY c.customer_id, c.customer_name
ORDER BY revenue DESC;
