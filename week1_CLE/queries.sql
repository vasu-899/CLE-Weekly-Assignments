/* ============================================================
   CLE Week 1: 15 SQL Queries (T-SQL / SQL Server)
   Dataset: customers, products, orders, order_items
   Net revenue = quantity * unit_price * (1 - discount)
   This formula calculates the sales amount after discount.
   Only completed orders are used to calculate revenue.
   See README.md for assumptions.
   ============================================================ */

/* ------------------------------------------------------------
   Setup: cleaned views
   The dataset may contain duplicate orders and invalid order items.
   The first view keeps one row for each order ID using ROW_NUMBER.
   The second view keeps items with a product ID and positive quantity.
   These views help avoid incorrect counts and revenue calculations.
   Q14 uses the original tables to check the data quality.
   ------------------------------------------------------------ */
GO
CREATE OR ALTER VIEW clean_orders AS
SELECT order_id, customer_id, order_date, status, payment_method
FROM (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY order_date) AS rn
    FROM orders
) x
WHERE rn = 1;
GO
CREATE OR ALTER VIEW clean_order_items AS
SELECT order_id, product_id, quantity, unit_price, discount
FROM order_items
WHERE product_id IS NOT NULL
  AND quantity > 0;
GO

/* ============================================================
   A. SELECT AND FILTER
   ============================================================ */

-- Q1. Regional customer list.
-- Request: Sales team needs a list of customers from one state.
-- Here we use Texas and sort customer names from A to Z.
-- Returns: customer_id, name, city, segment.
-- Change Texas if needed based on the dataset.
SELECT customer_id, name, city, segment
FROM customers
WHERE state = 'Texas'
ORDER BY name;

-- Q2. Premium product list.
-- Request: The merchandising team needs a list of expensive products.
-- We select Electronics products above 500 and sort by highest price.
-- Returns: product_id, product_name, category, unit_price.
-- Change Electronics if needed based on the dataset.
SELECT product_id, product_name, category, unit_price
FROM products
WHERE category = 'Electronics'
  AND unit_price > 500
ORDER BY unit_price DESC;

-- Q3. Monthly order extract.
-- Request: The operations team needs orders placed in January 2026.
-- We exclude cancelled orders and use the cleaned order data.
-- Returns: order_id, customer_id, order_date, status.
SELECT order_id, customer_id, order_date, status
FROM clean_orders
WHERE order_date >= '2026-01-01'
  AND order_date <  '2026-02-01'
  AND status <> 'Cancelled';

/* ============================================================
   B. SUMMARIZE WITH AGGREGATES
   ============================================================ */

-- Q4. Order status report.
-- Request: The operations team wants to know how many orders have each status.
-- We group orders by status and show the largest count first.
-- Returns: status, order_count.
SELECT status, COUNT(*) AS order_count
FROM clean_orders
GROUP BY status
ORDER BY order_count DESC;

-- Q5. Net revenue by category.
-- Request: The finance team wants to know the revenue of each product category.
-- We join the three tables and calculate revenue after discount.
-- Only completed orders are included, with highest revenue first.
-- Returns: category, net_revenue.
SELECT p.category,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS net_revenue
FROM clean_order_items oi
JOIN clean_orders o ON o.order_id   = oi.order_id
JOIN products     p ON p.product_id = oi.product_id
WHERE o.status = 'Completed'
GROUP BY p.category
ORDER BY net_revenue DESC;

-- Q6. Monthly revenue trend.
-- Request: The CFO wants to see how sales revenue changes each month.
-- We group completed orders by year and month and calculate net revenue.
-- The results are sorted from the earliest month to the latest.
-- Returns: year, month, net_revenue.
SELECT YEAR(o.order_date)  AS order_year,
       MONTH(o.order_date) AS order_month,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS net_revenue
FROM clean_orders o
JOIN clean_order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed'
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY order_year, order_month;

/* ============================================================
   C. COMBINE TABLES
   ============================================================ */

-- Q7. Top 10 products.
-- Request: The category manager wants to find the best-selling products by revenue.
-- We calculate total units sold and net revenue for completed orders.
-- TOP 10 gives the ten products with the highest net revenue.
-- Returns: product_name, units_sold, net_revenue.
SELECT TOP 10
       p.product_name,
       SUM(oi.quantity) AS units_sold,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS net_revenue
FROM clean_order_items oi
JOIN clean_orders o ON o.order_id   = oi.order_id
JOIN products     p ON p.product_id = oi.product_id
WHERE o.status = 'Completed'
GROUP BY p.product_id, p.product_name
ORDER BY net_revenue DESC;

-- Q8. Order listing with customer details.
-- Request: The customer service team needs details of the latest 20 orders.
-- We join orders with customers to get their names and cities.
-- The newest orders are shown first.
-- Returns: order_id, order_date, name, city, status.
SELECT TOP 20
       o.order_id, o.order_date, c.name, c.city, o.status
FROM clean_orders o
JOIN customers c ON c.customer_id = o.customer_id
ORDER BY o.order_date DESC, o.order_id DESC;

-- Q9. Customers with no orders.
-- Request: The marketing team wants to contact customers who never ordered.
-- LEFT JOIN keeps all customers, even if they have no matching order.
-- We select customers whose matching order ID is NULL.
-- Returns: customer_id, name, signup_date.
SELECT c.customer_id, c.name, c.signup_date
FROM customers c
LEFT JOIN clean_orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

/* ============================================================
   D. ADD BUSINESS LOGIC
   ============================================================ */

-- Q10. Average order value.
-- Request: The finance team wants the average value of a completed order.
-- First, a CTE calculates the total net revenue of each completed order.
-- Then AVG calculates the average of those order totals.
-- Returns: avg_order_value.
WITH order_totals AS (
    SELECT o.order_id,
           SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS order_value
    FROM clean_orders o
    JOIN clean_order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Completed'
    GROUP BY o.order_id
)
SELECT AVG(order_value) AS avg_order_value
FROM order_totals;

-- Q11. Repeat customers.
-- Request: The CRM team wants to identify customers who order more than once.
-- We count unique completed orders for each customer.
-- HAVING keeps only customers with more than one completed order.
-- Returns: customer_id, name, order_count.
SELECT c.customer_id, c.name, COUNT(DISTINCT o.order_id) AS order_count
FROM customers c
JOIN clean_orders o ON o.customer_id = c.customer_id
WHERE o.status = 'Completed'
GROUP BY c.customer_id, c.name
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY order_count DESC;

-- Q12. Order size bands.
-- Request: The sales team wants to group completed orders by their total value.
-- First, calculate the total revenue of each order using a CTE.
-- Use CASE to label orders as Small (below 1000), Medium (1000 to 5000),
-- or Large (above 5000), then count orders in each group.
-- Returns: order_band, order_count.
WITH order_totals AS (
    SELECT o.order_id,
           SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS order_value
    FROM clean_orders o
    JOIN clean_order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Completed'
    GROUP BY o.order_id
),
banded AS (
    SELECT order_id,
           CASE WHEN order_value < 1000   THEN 'Small'
                WHEN order_value <= 5000  THEN 'Medium'
                ELSE 'Large'
           END AS order_band
    FROM order_totals
)
SELECT order_band, COUNT(*) AS order_count
FROM banded
GROUP BY order_band
ORDER BY CASE order_band WHEN 'Small' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END;

-- Q13. Segment summary.
-- Request: The account team needs a sales summary for each customer segment.
-- We count unique customers and orders and calculate total net revenue.
-- Only completed orders with valid items are included.
-- Returns: segment, customers, orders, net_revenue.
SELECT c.segment,
       COUNT(DISTINCT c.customer_id) AS customers,
       COUNT(DISTINCT o.order_id)    AS orders,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS net_revenue
FROM customers c
JOIN clean_orders      o  ON o.customer_id = c.customer_id
JOIN clean_order_items oi ON oi.order_id   = o.order_id
WHERE o.status = 'Completed'
GROUP BY c.segment;

/* ============================================================
   E. CHECK THE DATA
   ============================================================ */

-- Q14. Data quality check.
-- Request: The data team wants to find duplicate orders and invalid order items.
-- First, find order IDs that appear more than once.
-- Next, count items with a missing product ID or quantity of zero or less.
-- We use the original tables so the cleaning views do not hide errors.
-- Returns: two result sets.

-- Find order IDs that appear more than once.
SELECT order_id, COUNT(*) AS occurrences
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Count items with missing product IDs or quantities of zero or less.
SELECT COUNT(*) AS bad_rows
FROM order_items
WHERE product_id IS NULL
   OR quantity <= 0;

-- Q15. Latest order per customer.
-- Request: The customer success team wants the latest order for each customer.
-- ROW_NUMBER ranks each customer's orders from newest to oldest.
-- We select rank 1 to get one latest order per customer.
-- Returns: customer_id, order_id, order_date.
WITH ranked AS (
    SELECT customer_id, order_id, order_date,
           ROW_NUMBER() OVER (PARTITION BY customer_id
                              ORDER BY order_date DESC, order_id DESC) AS rn
    FROM clean_orders
)
SELECT customer_id, order_id, order_date
FROM ranked
WHERE rn = 1;
