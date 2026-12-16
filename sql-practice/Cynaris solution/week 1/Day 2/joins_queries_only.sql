-- JOIN PRACTICE: queries only (open joins_practice.db first, the data is already inside)
-- Run one query at a time: click inside it and press Shift+F5 in DB Browser for SQLite
-- Tables: customers, orders, order_items, products, city_regions, employees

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
