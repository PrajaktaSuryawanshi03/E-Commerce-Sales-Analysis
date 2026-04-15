SELECT COUNT(*) FROM raw_data;
SELECT * FROM raw_data
LIMIT 1000;


CREATE TABLE cleaned_data AS
SELECT 
    Order_id,
    order_date,
    ship_date,
    ship_mode,
    customer_name,
    segment,
    state,
    country,
    market,
    region,
    category,
    sub_category,
    product_name,
    sales,
    quantity,
    discount,
    profit,
    shipping_cost,
    order_priority,
    year
FROM raw_data;
select * from cleaned_data;


--Altererd the case of column names to not get any issue  while writing the name of 
--column next time and small case being the standard case for coding.
ALTER TABLE cleaned_data RENAME COLUMN "Ship_date" TO ship_date;
ALTER TABLE cleaned_data RENAME COLUMN "Ship_mode" TO ship_mode;
ALTER TABLE cleaned_data RENAME COLUMN "Customer_name" TO customer_name;
ALTER TABLE cleaned_data RENAME COLUMN "Segment" TO segment;
ALTER TABLE cleaned_data RENAME COLUMN "State" TO state;
select * from cleaned_data;

--used to check the data type 
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'cleaned_data';

--remove commas
UPDATE cleaned_data
SET 
    sales = REPLACE(sales, ',', ''),
    profit = REPLACE(profit, ',', '');

-
ALTER TABLE cleaned_data
ALTER COLUMN sales TYPE numeric USING sales::numeric,
ALTER COLUMN profit TYPE numeric USING profit::numeric,
ALTER COLUMN discount TYPE numeric USING discount::numeric,
ALTER COLUMN quantity TYPE integer USING quantity::integer;


--Converting unit to millions
CREATE OR REPLACE FUNCTION to_million(num NUMERIC)
RETURNS NUMERIC AS
$$
BEGIN
    RETURN ROUND(num / 1000000.0, 2);
END;
$$ LANGUAGE plpgsql;

--Final analysis 
--1. Total Sales & Profit
SELECT 
    to_million(SUM(sales)) AS total_sales_million,
    to_million(SUM(profit)) AS total_profit_million
FROM cleaned_data;

--2. Number of orders
SELECT 
    ROUND(COUNT(*)/1000.0, 2) AS total_orders_k
FROM cleaned_data;

--3. Top 10 Products by Sales
SELECT 
    product_name,
    SUM(sales) AS total_sales
FROM cleaned_data
GROUP BY product_name
ORDER BY total_sales DESC
LIMIT 10;

--4. Year over year sales trend
SELECT 
    "year",
    to_million(SUM("sales")) AS sales_million,
    to_million(SUM("profit")) AS profit_million
FROM cleaned_data
GROUP BY "year"
ORDER BY "year";

--5. Sales and profit by Category
SELECT 
    "category",
    to_million(SUM("sales")) AS sales_million,
    to_million(SUM("profit")) AS profit_million
FROM cleaned_data
GROUP BY "category"
ORDER BY sales_million DESC;

--6. Sales and profit by Segment
SELECT 
    "segment",
    to_million(SUM("sales")) AS sales_million,
    to_million(SUM("profit")) AS profit_million
FROM cleaned_data
GROUP BY "segment"
ORDER BY sales_million DESC;

--7. Sum of Sales by Market
SELECT 
    "market",
    to_million(SUM("sales")) AS sales_million
FROM cleaned_data
GROUP BY "market"
ORDER BY sales_million DESC;

--8. Top 5 Products in EACH Category
SELECT *
FROM (
    SELECT 
        "category",
        "product_name",
        ROUND(SUM("sales")/1000.0, 2) AS sales_thousand,
        ROW_NUMBER() OVER (
            PARTITION BY "category"
            ORDER BY SUM("sales") DESC
        ) AS rn
    FROM cleaned_data
    GROUP BY "category", "product_name"
) t
WHERE rn <= 5
ORDER BY "category", rn;

--9.Segment wise Profit Margin
SELECT 
    "segment",
    
    SUM("sales") AS total_sales,
    
    ROUND( (SUM("sales") * 100.0) / SUM(SUM("sales")) OVER (), 2 ) 
    AS percent_total_sales,
    
    SUM("profit") AS total_profit,
    
    ROUND( (SUM("profit") * 100.0) / SUM(SUM("profit")) OVER (), 2 ) 
    AS percent_total_profit,
    
    ROUND( (SUM("profit") * 100.0) / SUM("sales"), 2 ) 
    AS profit_margin

FROM cleaned_data
GROUP BY "segment"
ORDER BY total_sales DESC;

--10. Category wise Profit Margin
SELECT 
    "category",
    
    SUM("sales") AS total_sales,
    
    ROUND( (SUM("sales") * 100.0) / SUM(SUM("sales")) OVER (), 2 ) 
    AS percent_total_sales,
    
    SUM("profit") AS total_profit,
    
    ROUND( (SUM("profit") * 100.0) / SUM(SUM("profit")) OVER (), 2 ) 
    AS percent_total_profit,
    
    ROUND( (SUM("profit") * 100.0) / SUM("sales"), 2 ) 
    AS profit_margin

FROM cleaned_data
GROUP BY "category"
ORDER BY total_sales DESC;

--11. Monthly Sales Trend
SELECT 
    EXTRACT(YEAR FROM "order_date"::date) AS year,
    EXTRACT(MONTH FROM "order_date"::date) AS month,
    
    ROUND(SUM("sales") / 1000000.0, 1) AS sales_million

FROM cleaned_data
GROUP BY year, month
ORDER BY year, month;

