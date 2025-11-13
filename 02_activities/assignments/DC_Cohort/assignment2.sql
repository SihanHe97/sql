/* ASSIGNMENT 2 */
/* SECTION 2 */

-- COALESCE
/* 1. Our favourite manager wants a detailed long list of products, but is afraid of tables! 
We tell them, no problem! We can produce a list with all of the appropriate details. 

Using the following syntax you create our super cool and not at all needy manager a list:

SELECT 
product_name || ', ' || product_size|| ' (' || product_qty_type || ')'
FROM product

But wait! The product table has some bad data (a few NULL values). 
Find the NULLs and then using COALESCE, replace the NULL with a 
blank for the first problem, and 'unit' for the second problem. 

HINT: keep the syntax the same, but edited the correct components with the string. 
The `||` values concatenate the columns into strings. 
Edit the appropriate columns -- you're making two edits -- and the NULL rows will be fixed. 
All the other rows will remain the same.) */

/* Here is the code that only removes the NULL in columns*/
SELECT
	COALESCE(product_size, '') AS product_size,
	COALESCE(product_qty_type, 'unit') AS product_qty_type
FROM product;



/* I was not sure if you want us to direct make a list without NULL entry, so I made the list in addition to the column NULL removal*/
SELECT
	product_name || ', ' || COALESCE(product_size, '')|| ' (' || COALESCE(product_qty_type, 'unit') || ')'
FROM product;



--Windowed Functions
/* 1. Write a query that selects from the customer_purchases table and numbers each customer’s  
visits to the farmer’s market (labeling each market date with a different number). 
Each customer’s first visit is labeled 1, second visit is labeled 2, etc. 

You can either display all rows in the customer_purchases table, with the counter changing on
each new market date for each customer, or select only the unique market dates per customer 
(without purchase details) and number those visits. 
HINT: One of these approaches uses ROW_NUMBER() and one uses DENSE_RANK(). */

SELECT
	customer_id,
	market_date,
	ROW_NUMBER ( ) OVER (
		PARTITION BY customer_id
		ORDER BY market_date
	) AS visit_number
FROM customer_purchases;

/* 2. Reverse the numbering of the query from a part so each customer’s most recent visit is labeled 1, 
then write another query that uses this one as a subquery (or temp table) and filters the results to 
only the customer’s most recent visit. */

SELECT * 
FROM (
	SELECT
		customer_id,
		market_date,
		ROW_NUMBER() OVER (
			PARTITION BY customer_id
			ORDER BY market_date DESC
		) AS Recency_based_ranking
	FROM customer_purchases
)  t
WHERE Recency_based_ranking = 1;


/* 3. Using a COUNT() window function, include a value along with each row of the 
customer_purchases table that indicates how many different times that customer has purchased that product_id. */

SELECT
	customer_id,
	product_id,
	COUNT(*) AS purchase_frequency
FROM customer_purchases
GROUP BY customer_id, product_id;

-- String manipulations
/* 1. Some product names in the product table have descriptions like "Jar" or "Organic". 
These are separated from the product name with a hyphen. 
Create a column using SUBSTR (and a couple of other commands) that captures these, but is otherwise NULL. 
Remove any trailing or leading whitespaces. Don't just use a case statement for each product! 

| product_name               | description |
|----------------------------|-------------|
| Habanero Peppers - Organic | Organic     |

Hint: you might need to use INSTR(product_name,'-') to find the hyphens. INSTR will help split the column. */

SELECT
	product_name,
	CASE
		WHEN INSTR(product_name, '-') > 0 THEN
			TRIM(SUBSTR(product_name, INSTR(product_name, '-') + 1))
		ELSE
			NULL
		END AS description
FROM product;


/* 2. Filter the query to show any product_size value that contain a number with REGEXP. */

SELECT *
FROM product
WHERE product_size REGEXP '[0-9]' ;

-- UNION
/* 1. Using a UNION, write a query that displays the market dates with the highest and lowest total sales.*/
/* Then hint descriptions somehow give me errors, so I deleted them.*/

/* create a temp table for the total sale values for each day*/
DROP TABLE IF EXISTS sale_value_summary;

CREATE TEMPORARY TABLE sale_value_summary AS
SELECT market_date,
	SUM(COALESCE(quantity,0) * COALESCE(cost_to_customer_per_qty, 0)) as total_scales_value_per_day
FROM customer_purchases
GROUP BY market_date;

/* find the highest sale day*/
DROP TABLE IF EXISTS top_sale;

CREATE TEMPORARY TABLE top_sale AS
SELECT *
FROM sale_value_summary
ORDER BY total_scales_value_per_day DESC
LIMIT 1;

/* find the lowest sale day*/
DROP TABLE IF EXISTS worst_sale;

CREATE TEMPORARY TABLE worst_sale AS
SELECT *
FROM sale_value_summary
ORDER BY total_scales_value_per_day
LIMIT 1;

/* combine top and worst sale days with UNION function */
SELECT *
FROM top_sale
UNION
SELECT *
FROM worst_sale;



/* SECTION 3 */

-- Cross Join
/*1. Suppose every vendor in the `vendor_inventory` table had 5 of each of their products to sell to **every** 
customer on record. How much money would each vendor make per product? 
Show this by vendor_name and product name, rather than using the IDs.

HINT: Be sure you select only relevant columns and rows. 
Remember, CROSS JOIN will explode your table rows, so CROSS JOIN should likely be a subquery. 
Think a bit about the row counts: how many distinct vendors, product names are there (x)?
How many customers are there (y). 
Before your final group by you should have the product of those two queries (x*y).  */

WITH c AS (
	SELECT COUNT(*) AS n_customers
	FROM customer
)
SELECT
	v.vendor_name,
	vi.vendor_id,
	p.product_name,
	vi.product_id,
	5 * vi.original_price * c.n_customers AS total_earnings
FROM vendor_inventory vi
JOIN vendor v ON v.vendor_id = vi.vendor_id
JOIN product p ON p.product_id = vi.product_id
CROSS JOIN c
GROUP BY v.vendor_name, p.product_name;


-- INSERT
/*1.  Create a new table "product_units". 
This table will contain only products where the `product_qty_type = 'unit'`. 
It should use all of the columns from the product table, as well as a new column for the `CURRENT_TIMESTAMP`.  
Name the timestamp column `snapshot_timestamp`. */

drop table if exists product_units;

CREATE TABLE product_units AS
SELECT
	*,
	CURRENT_TIMESTAMP AS snapshot_timestamp
FROM product
WHERE product_qty_type = 'unit';

/*2. Using `INSERT`, add a new row to the product_units table (with an updated timestamp). 
This can be any product you desire (e.g. add another record for Apple Pie). */

INSERT INTO product_units (product_id, product_name, product_size, product_category_id, product_qty_type, snapshot_timestamp)
VALUES (7, 'Apple Pie', 'small', '3', 'unit',  CURRENT_TIMESTAMP);

-- DELETE
/* 1. Delete the older record for the whatever product you added. 

HINT: If you don't specify a WHERE clause, you are going to have a bad time.*/

CREATE TEMP TABLE newest_product AS
	SELECT product_id, snapshot_timestamp
	FROM product_units
	ORDER BY snapshot_timestamp DESC
	LIMIT 1;
	
DELETE FROM product_units
WHERE product_id = (SELECT product_id FROM newest_product)
AND snapshot_timestamp < (SELECT snapshot_timestamp FROM newest_product);

-- UPDATE
/* 1.We want to add the current_quantity to the product_units table. 
First, add a new column, current_quantity to the table using the following syntax.

ALTER TABLE product_units
ADD current_quantity INT;

Then, using UPDATE, change the current_quantity equal to the last quantity value from the vendor_inventory details.

HINT: This one is pretty hard. 
First, determine how to get the "last" quantity per product. 
Second, coalesce null values to 0 (if you don't have null values, figure out how to rearrange your query so you do.) 
Third, SET current_quantity = (...your select statement...), remembering that WHERE can only accommodate one column. 
Finally, make sure you have a WHERE statement to update the right row, 
	you'll need to use product_units.product_id to refer to the correct row within the product_units table. 
When you have all of these components, you can run the update statement. */


ALTER TABLE product_units
ADD current_quantity INT;

/* find the last quantity for each product */
drop table if EXISTS newest_quant;
CREATE TEMPORARY TABLE newest_quant AS
SELECT *
FROM (
	SELECT
		*,
		ROW_NUMBER() OVER (
			PARTITION BY product_id
			ORDER BY market_date DESC
		) AS order_number
	FROM vendor_inventory
) ranked
WHERE order_number = 1;

/* replace all NULL with 0 value*/
UPDATE product_units AS pu
SET current_quantity = COALESCE(nq.quantity, 0)
FROM newest_quant AS nq
WHERE pu.product_id = nq.product_id;

UPDATE product_units AS pu
SET current_quantity = 0
WHERE NOT EXISTS (SELECT 1 FROM newest_quant nq WHERE nq.product_id = pu.product_id);





