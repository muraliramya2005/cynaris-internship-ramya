-- ============================================================
-- SQL SUBQUERIES AND CTEs (open subqueries_practice.db first)
-- Table: sales(sale_id, sale_date, customer_name, city, region, salesperson,
--              product, category, quantity, unit_price, amount, status)
-- amount = quantity * unit_price (INR)
-- Run one query at a time: click inside it and press Shift+F5
-- ============================================================

-- Q1 NON-CORRELATED subquery: completed sales above the overall average
-- The inner query runs ONCE and returns a single number (14345.78)
SELECT sale_id, region, product, amount
FROM sales
WHERE status = 'Completed'
  AND amount > (SELECT AVG(amount)
                FROM sales
                WHERE status = 'Completed')
ORDER BY amount DESC;

-- Q2 CORRELATED subquery (warm-up): sales above THEIR OWN region's average
-- The inner query runs once per outer row, because it uses s.region from the outer query
SELECT s.sale_id, s.region, s.product, s.amount
FROM sales AS s
WHERE s.status = 'Completed'
  AND s.amount > (SELECT AVG(s2.amount)
                  FROM sales AS s2
                  WHERE s2.region = s.region
                    AND s2.status = 'Completed')
ORDER BY s.region, s.amount DESC;

-- Q3 CORRELATED subquery: top performer (highest revenue salesperson) per region
-- Nested version: the same revenue-per-person query has to be written twice
SELECT r.region, r.salesperson, r.revenue
FROM (SELECT region, salesperson, SUM(amount) AS revenue
      FROM sales
      WHERE status = 'Completed'
      GROUP BY region, salesperson) AS r
WHERE r.revenue = (SELECT MAX(r2.revenue)
                   FROM (SELECT region, salesperson, SUM(amount) AS revenue
                         FROM sales
                         WHERE status = 'Completed'
                         GROUP BY region, salesperson) AS r2
                   WHERE r2.region = r.region)
ORDER BY r.region;

-- Q4 Q3 REWRITTEN AS A CTE (WITH clause): same result, written once and easier to read
WITH rep_revenue AS (
    SELECT region, salesperson, SUM(amount) AS revenue
    FROM sales
    WHERE status = 'Completed'
    GROUP BY region, salesperson
)
SELECT r.region, r.salesperson, r.revenue
FROM rep_revenue AS r
WHERE r.revenue = (SELECT MAX(r2.revenue)
                   FROM rep_revenue AS r2
                   WHERE r2.region = r.region)
ORDER BY r.region;

-- Q5 TWO CHAINED CTEs: the second CTE reads from the first
-- Step 1 rep_revenue: revenue per salesperson
-- Step 2 region_stats: best revenue and total revenue per region
-- Final: top performer per region and their share of the region's revenue
WITH rep_revenue AS (
    SELECT region, salesperson, SUM(amount) AS revenue
    FROM sales
    WHERE status = 'Completed'
    GROUP BY region, salesperson
),
region_stats AS (
    SELECT region,
           MAX(revenue) AS best_revenue,
           SUM(revenue) AS region_revenue
    FROM rep_revenue
    GROUP BY region
)
SELECT r.region, r.salesperson, r.revenue,
       ROUND(100.0 * r.revenue / s.region_revenue, 1) AS pct_of_region
FROM rep_revenue AS r
JOIN region_stats AS s
  ON s.region = r.region AND r.revenue = s.best_revenue
ORDER BY r.region;
