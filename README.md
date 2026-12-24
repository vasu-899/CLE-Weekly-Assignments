# Week 1 - SQL Exercise: 15 Corporate Queries

## Project Overview

This exercise is part of the CLE Data Engineering roadmap. The main purpose is to practice SQL using a retail dataset and solve 15 business-related questions.

All 15 queries are available in `sql/queries.sql`. Each query includes comments explaining the business request, query logic and expected output columns.

## Database and Tools

- Microsoft SQL Server (T-SQL)
- Visual Studio Code
- Git and GitHub

## Dataset

The retail dataset contains four tables:

- `customers`: Customer information.
- `products`: Product details and prices.
- `orders`: Order information and status.
- `order_items`: Product quantity, price and discount for each order.

## Assumptions

- **Net revenue:** Calculated using `quantity * unit_price * (1 - discount)`. Discount is stored as a fraction. For example, 0.10 means a 10% discount.
- **Completed orders:** Q5, Q6, Q7, Q10, Q11, Q12 and Q13 use only orders with the status `Completed`.
- **Duplicate orders:** The `clean_orders` view keeps one record for each `order_id` to avoid counting the same order more than once. It selects the earliest order date; if duplicate rows have conflicting details and the same date, the selected row may not be predictable. Q14 checks the original `orders` table for duplicates.
- **Invalid order items:** The `clean_order_items` view excludes records with a missing `product_id` or a quantity of zero or less. Q14 checks these records in the original table.
- **Q1 and Q2:** Texas and Electronics are example values. They can be changed based on the available dataset.
- **Q3:** Orders with the status `Cancelled` are excluded. Pending and Returned orders are included.
- **Q4, Q8, Q9 and Q15:** All order statuses are considered using the cleaned orders view.
- **Q9:** A customer with no orders means a customer who has never placed an order, regardless of order status.
- **Q12:** Orders are divided into three groups based on their total value: Small (below 1,000), Medium (1,000 to 5,000, inclusive), and Large (above 5,000).
- **Q10, Q12 and Q13:** The inner joins include completed orders that have at least one valid order item. In Q13, only customers with such orders are counted.

## SQL Concepts Used

- SELECT, WHERE and ORDER BY
- GROUP BY and aggregate functions
- INNER JOIN and LEFT JOIN
- Common Table Expressions (CTEs)
- CASE statements
- ROW_NUMBER() window function
- SQL views and data quality checks

## How to Run the Queries

1. Connect to Microsoft SQL Server using VS Code.
2. Create or select the retail database and import the dataset into the four required tables.
3. Open `sql/queries.sql`.
4. Run the setup section at the top of the file to create `clean_orders` and `clean_order_items`.
5. Run each query separately, from Q1 to Q15.
6. Check the results against the business requirements. Q14 returns two result sets.

## Compatibility

The queries are written for SQL Server. For MySQL or PostgreSQL, replace `TOP n` with `LIMIT n`, use `CREATE OR REPLACE VIEW` instead of `CREATE OR ALTER VIEW`, remove `GO`, and adjust date functions and other database-specific syntax where required.


