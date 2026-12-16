SELECT COUNT(*) AS total_sales,
       COUNT(DISTINCT customer_name) AS unique_customers
FROM sales;