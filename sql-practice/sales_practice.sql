-- ============================================================
-- SQL PRACTICE: 10 SELECT queries on a sample sales table
-- Dialect: SQLite (standard SQL; works in MySQL/PostgreSQL with minor tweaks)
-- Operators covered: WHERE, AND, OR, NOT, LIKE, IN, BETWEEN, IS NULL
-- ============================================================

-- ---------- SETUP: sample database ----------
DROP TABLE IF EXISTS sales;
CREATE TABLE sales (
    sale_id       INTEGER PRIMARY KEY,
    sale_date     TEXT,      -- YYYY-MM-DD
    customer_name TEXT,
    email         TEXT,      -- NULL = not collected
    city          TEXT,
    product       TEXT,
    category      TEXT,
    quantity      INTEGER,
    unit_price    REAL,      -- INR
    discount_pct  REAL,      -- NULL = no discount recorded
    status        TEXT       -- Completed / Pending / Cancelled / Returned
);

INSERT INTO sales VALUES
(1 ,'2026-01-05','Aarav Sharma'  ,'aarav.s@mail.com' ,'Bengaluru','Smartphone'   ,'Electronics' ,1 ,24999,5   ,'Completed'),
(2 ,'2026-01-09','Meera Iyer'    ,'meera.i@mail.com' ,'Chennai'  ,'Office Chair' ,'Furniture'   ,2 ,6500 ,NULL,'Completed'),
(3 ,'2026-01-14','Karan Mehta'   ,NULL               ,'Mumbai'   ,'Headphones'   ,'Electronics' ,3 ,1999 ,10  ,'Completed'),
(4 ,'2026-01-20','Ananya Rao'    ,'ananya.r@mail.com','Bengaluru','Notebook Pack','Stationery'  ,10,150  ,NULL,'Completed'),
(5 ,'2026-01-27','Rohit Verma'   ,'rohit.v@mail.com' ,'Delhi'    ,'Laptop'       ,'Electronics' ,1 ,55000,8   ,'Pending'),
(6 ,'2026-02-02','Priya Nair'    ,'priya.n@mail.com' ,'Hyderabad','Study Table'  ,'Furniture'   ,1 ,8200 ,NULL,'Completed'),
(7 ,'2026-02-06','Arjun Reddy'   ,NULL               ,'Hyderabad','Smartphone'   ,'Electronics' ,2 ,22999,5   ,'Cancelled'),
(8 ,'2026-02-11','Divya Menon'   ,'divya.m@mail.com' ,'Bengaluru','Gel Pens'     ,'Stationery'  ,25,40   ,NULL,'Completed'),
(9 ,'2026-02-15','Aarav Sharma'  ,'aarav.s@mail.com' ,'Bengaluru','Wireless Mouse','Electronics' ,2 ,899  ,NULL,'Completed'),
(10,'2026-02-19','Sneha Kulkarni','sneha.k@mail.com' ,'Pune'     ,'Bookshelf'    ,'Furniture'   ,1 ,7400 ,12  ,'Returned'),
(11,'2026-02-25','Vikram Singh'  ,'vikram.s@mail.com','Delhi'    ,'Smartwatch'   ,'Electronics' ,1 ,12999,10  ,'Completed'),
(12,'2026-03-03','Meera Iyer'    ,'meera.i@mail.com' ,'Chennai'  ,'Desk Lamp'    ,'Furniture'   ,3 ,1200 ,NULL,'Completed'),
(13,'2026-03-08','Karan Mehta'   ,NULL               ,'Mumbai'   ,'Smartphone'   ,'Electronics' ,1 ,24999,NULL,'Pending'),
(14,'2026-03-12','Ananya Rao'    ,'ananya.r@mail.com','Bengaluru','Laptop'       ,'Electronics' ,1 ,58000,10  ,'Completed'),
(15,'2026-03-18','Rahul Joshi'   ,'rahul.j@mail.com' ,'Mumbai'   ,'Stapler'      ,'Stationery'  ,5 ,120  ,NULL,'Completed'),
(16,'2026-03-22','Priya Nair'    ,'priya.n@mail.com' ,'Hyderabad','Headphones'   ,'Electronics' ,2 ,2499 ,5   ,'Completed'),
(17,'2026-03-29','Aditi Kapoor'  ,'aditi.k@mail.com' ,'Delhi'    ,'Sofa Set'     ,'Furniture'   ,1 ,32000,15  ,'Completed'),
(18,'2026-04-04','Arjun Reddy'   ,NULL               ,'Hyderabad','Phone Case'   ,'Accessories' ,4 ,499  ,NULL,'Completed'),
(19,'2026-04-09','Divya Menon'   ,'divya.m@mail.com' ,'Bengaluru','Smartphone'   ,'Electronics' ,1 ,26999,7   ,'Completed'),
(20,'2026-04-15','Vikram Singh'  ,'vikram.s@mail.com','Delhi'    ,'Notebook Pack','Stationery'  ,6 ,150  ,NULL,'Cancelled'),
(21,'2026-04-21','Sneha Kulkarni','sneha.k@mail.com' ,'Pune'     ,'Phone Case'   ,'Accessories' ,3 ,599  ,NULL,'Completed'),
(22,'2026-04-28','Rohit Verma'   ,'rohit.v@mail.com' ,'Delhi'    ,'Wireless Mouse','Electronics',4 ,999  ,NULL,'Completed'),
(23,'2026-05-03','Aarav Sharma'  ,'aarav.s@mail.com' ,'Bengaluru','Office Chair' ,'Furniture'   ,1 ,7200 ,NULL,'Pending'),
(24,'2026-05-10','Meera Iyer'    ,'meera.i@mail.com' ,'Chennai'  ,'Smartwatch'   ,'Electronics' ,1 ,13999,10  ,'Completed'),
(25,'2026-05-16','Rahul Joshi'   ,'rahul.j@mail.com' ,'Mumbai'   ,'Laptop'       ,'Electronics' ,1 ,61000,NULL,'Completed'),
(26,'2026-05-22','Aditi Kapoor'  ,'aditi.k@mail.com' ,'Delhi'    ,'Gel Pens'     ,'Stationery'  ,12,40   ,NULL,'Completed'),
(27,'2026-05-30','Karan Mehta'   ,NULL               ,'Mumbai'   ,'Headphones'   ,'Electronics' ,1 ,1999 ,NULL,'Returned'),
(28,'2026-06-05','Priya Nair'    ,'priya.n@mail.com' ,'Hyderabad','Smartphone'   ,'Electronics' ,1 ,23999,5   ,'Completed'),
(29,'2026-06-12','Ananya Rao'    ,'ananya.r@mail.com','Bengaluru','Phone Case'   ,'Accessories' ,2 ,499  ,NULL,'Completed'),
(30,'2026-06-18','Divya Menon'   ,'divya.m@mail.com' ,'Bengaluru','Smartwatch'   ,'Electronics' ,2 ,12999,10  ,'Completed');

-- ---------- QUERIES ----------

-- Q1: AND -- completed bulk orders (3 or more units)
SELECT sale_id, customer_name, product, quantity, status
FROM sales
WHERE status = 'Completed' AND quantity >= 3;

-- Q2: OR with parentheses -- Bengaluru or Mumbai orders that are still Pending
SELECT sale_id, customer_name, city, product, status
FROM sales
WHERE (city = 'Bengaluru' OR city = 'Mumbai') AND status = 'Pending';

-- Q3: NOT -- every order that is not cancelled
SELECT sale_id, customer_name, product, status
FROM sales
WHERE NOT status = 'Cancelled'
ORDER BY sale_id
LIMIT 10;

-- Q4: LIKE (contains) -- products with 'Phone' anywhere in the name
SELECT sale_id, product, category, unit_price
FROM sales
WHERE product LIKE '%Phone%';

-- Q5: LIKE (starts with) + AND -- customers whose name starts with 'A' and who are in Delhi or Bengaluru
SELECT sale_id, customer_name, city, product
FROM sales
WHERE customer_name LIKE 'A%' AND city IN ('Delhi', 'Bengaluru');

-- Q6: IN + NOT IN -- South Indian cities, excluding Furniture and Stationery
SELECT sale_id, city, product, category
FROM sales
WHERE city IN ('Bengaluru', 'Chennai', 'Hyderabad')
  AND category NOT IN ('Furniture', 'Stationery');

-- Q7: BETWEEN (dates) -- Q1 2026 sales (BETWEEN is inclusive on both ends)
SELECT sale_id, sale_date, customer_name, product, status
FROM sales
WHERE sale_date BETWEEN '2026-01-01' AND '2026-03-31'
ORDER BY sale_date;

-- Q8: BETWEEN (numbers) + NOT -- mid-priced items (500 to 2,000) outside Accessories
SELECT sale_id, product, category, unit_price
FROM sales
WHERE unit_price BETWEEN 500 AND 2000
  AND NOT category = 'Accessories';

-- Q9: IS NULL -- orders with no email on file (data quality check)
SELECT sale_id, customer_name, city, email
FROM sales
WHERE email IS NULL;

-- Q10: Combined -- discounted, active orders that are Electronics OR priced above 5,000
-- (This is the result set exported to CSV below.)
SELECT sale_id, sale_date, customer_name, city, product, category,
       quantity, unit_price, discount_pct, status
FROM sales
WHERE discount_pct IS NOT NULL
  AND status NOT IN ('Cancelled', 'Returned')
  AND (category = 'Electronics' OR unit_price > 5000)
ORDER BY unit_price DESC;

-- ---------- EXPORT Q10 TO CSV (SQLite CLI) ----------
-- Run these dot-commands in the sqlite3 shell, then re-run Q10:
.headers on
.mode csv
.output discounted_active_sales.csv
SELECT sale_id, sale_date, customer_name, city, product, category,
       quantity, unit_price, discount_pct, status
FROM sales
WHERE discount_pct IS NOT NULL
  AND status NOT IN ('Cancelled', 'Returned')
  AND (category = 'Electronics' OR unit_price > 5000)
ORDER BY unit_price DESC;
.output stdout

-- Other tools:
--   MySQL:      add  INTO OUTFILE '/path/file.csv' FIELDS TERMINATED BY ','  to the query
--   PostgreSQL: \copy (SELECT ...) TO 'file.csv' WITH CSV HEADER
--   GUI tools:  run the query, then use "Export results" (DBeaver, DB Browser for SQLite, SSMS)
