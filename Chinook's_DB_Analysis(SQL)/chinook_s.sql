- ------------------------------------------------------OBJECTIVE QUESTIONS---------------------------------------------------------

-- Q1. Does any table have missing values or duplicates? If yes how would you handle it ?-----------------------------------

-- -- Checking for Null Values in customer table -- --
SELECT 
    SUM(CASE WHEN first_name IS NULL THEN 1 ELSE 0 END) AS missing_first_name,
    SUM(CASE WHEN last_name IS NULL THEN 1 ELSE 0 END) AS missing_last_name,
    SUM(CASE WHEN company IS NULL THEN 1 ELSE 0 END) AS missing_company,
    SUM(CASE WHEN state IS NULL THEN 1 ELSE 0 END) AS missing_state,
    SUM(CASE WHEN fax IS NULL THEN 1 ELSE 0 END) AS missing_fax
FROM customer;

-- -- Checking for Null Values in track table -- --
SELECT 
    SUM(CASE WHEN composer IS NULL THEN 1 ELSE 0 END) AS missing_composer
FROM track;

-- Checking Duplicate Records --

SELECT 
    first_name,
    last_name,
    email,
    COUNT(*) AS duplicate_count
FROM customer
GROUP BY first_name, last_name, email
HAVING COUNT(*) > 1;


SELECT 
    name,
    album_id,
    COUNT(*) AS duplicate_count
FROM track
GROUP BY name, album_id
HAVING COUNT(*) > 1;

-- Handling Missing Values --

SELECT 
    COALESCE(composer, 'Unknown Composer') AS composer_name
FROM track;


-- Q2   Find the top-selling tracks and top artist in the USA and identify their most famous genres.--

SELECT 
    t.name AS track_name,
    ar.name AS artist_name,
    g.name AS genre_name,
    SUM(il.quantity) AS total_sales,
    ROUND(SUM(il.unit_price * il.quantity),2) AS revenue
FROM invoice i
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN album al 
    ON t.album_id = al.album_id
JOIN artist ar 
    ON al.artist_id = ar.artist_id
JOIN genre g 
    ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY t.name, ar.name, g.name
ORDER BY total_sales DESC, revenue DESC;

-- Q3  What is the customer demographic breakdown (age, gender, location) of Chinook's customer base?   
-- it is possible to give answer of this question bescaue we dond have customer age and gender ? --

SELECT 
    country,
    COUNT(customer_id) AS total_customers
FROM customer
GROUP BY country
ORDER BY total_customers DESC;


-- Q4 Calculate the total revenue and number of invoices for each country, state, and city --

SELECT 
    billing_country AS country,
    billing_state AS state,
    billing_city AS city,
    COUNT(invoice_id) AS total_invoices,
    ROUND(SUM(total), 2) AS total_revenue
FROM invoice
GROUP BY 
    billing_country,
    billing_state,
    billing_city
ORDER BY total_revenue DESC;

-- Q5 Find the top 5 customers by total revenue in each country --

WITH customer_revenue AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,
        ROUND(SUM(i.total), 2) AS total_revenue
    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id
    GROUP BY 
        c.customer_id,
        customer_name,
        c.country
),

ranked_customers AS (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY country
               ORDER BY total_revenue DESC
           ) AS customer_rank
    FROM customer_revenue
)

SELECT 
    country,
    customer_name,
    total_revenue,
    customer_rank
FROM ranked_customers
WHERE customer_rank <= 5
ORDER BY country, customer_rank;



-- Q6 Identify the top-selling track for each customer --
WITH customer_track_sales AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        t.name AS track_name,
        SUM(il.quantity) AS total_purchases
    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id
    JOIN invoice_line il 
        ON i.invoice_id = il.invoice_id
    JOIN track t 
        ON il.track_id = t.track_id
    GROUP BY 
        c.customer_id,
        customer_name,
        t.name
),

ranked_tracks AS (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY customer_id
               ORDER BY total_purchases DESC
           ) AS track_rank
    FROM customer_track_sales
)

SELECT 
    customer_name,
    track_name,
    total_purchases
FROM ranked_tracks
WHERE track_rank = 1
ORDER BY customer_name;


-- Q7. Are there any patterns or trends in customer purchasing behavior (e.g., frequency of purchases, preferred payment methods, average order value)?

-- for Purchase Frequency Analysis

SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(i.invoice_id) AS total_purchases
FROM customer c
JOIN invoice i 
    ON c.customer_id = i.customer_id
GROUP BY 
    c.customer_id,
    customer_name
ORDER BY total_purchases DESC;

-- to get Average Order Value Analysis

SELECT 
    ROUND(AVG(total), 2) AS average_order_value
FROM invoice;

-- for Revenue Contribution by Customer


SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    ROUND(SUM(i.total), 2) AS total_revenue
FROM customer c
JOIN invoice i 
    ON c.customer_id = i.customer_id
GROUP BY 
    c.customer_id,
    customer_name
ORDER BY total_revenue DESC;

-- Q8. What is the customer churn rate?


WITH last_purchase AS (
    SELECT 
        customer_id,
        MAX(invoice_date) AS last_purchase_date
    FROM invoice
    GROUP BY customer_id
)

SELECT 
    COUNT(*) AS total_customers,
    
    SUM(
        CASE 
            WHEN last_purchase_date < (
                SELECT DATE_SUB(MAX(invoice_date), INTERVAL 6 MONTH)
                FROM invoice
            )
            THEN 1
            ELSE 0
        END
    ) AS churned_customers,

    ROUND(
        (
            SUM(
                CASE 
                    WHEN last_purchase_date < (
                        SELECT DATE_SUB(MAX(invoice_date), INTERVAL 6 MONTH)
                        FROM invoice
                    )
                    THEN 1
                    ELSE 0
                END
            ) * 100.0
        ) / COUNT(*),
        2
    ) AS churn_rate_percentage

FROM last_purchase;


-- Q9. Calculate the percentage of total sales contributed by each genre in the USA and identify the best-selling genres and artists.


WITH genre_sales AS (
    SELECT 
        g.name AS genre_name,
        ar.name AS artist_name,
        ROUND(SUM(il.unit_price * il.quantity), 2) AS genre_revenue
    FROM invoice i
    JOIN invoice_line il 
        ON i.invoice_id = il.invoice_id
    JOIN track t 
        ON il.track_id = t.track_id
    JOIN genre g 
        ON t.genre_id = g.genre_id
    JOIN album al 
        ON t.album_id = al.album_id
    JOIN artist ar 
        ON al.artist_id = ar.artist_id
    WHERE i.billing_country = 'USA'
    GROUP BY 
        g.name,
        ar.name
),

total_sales AS (
    SELECT 
        ROUND(SUM(il.unit_price * il.quantity), 2) AS total_usa_sales
    FROM invoice i
    JOIN invoice_line il 
        ON i.invoice_id = il.invoice_id
    WHERE i.billing_country = 'USA'
)

SELECT 
    gs.genre_name,
    gs.artist_name,
    gs.genre_revenue,
    
    ROUND(
        (gs.genre_revenue / ts.total_usa_sales) * 100,
        2
    ) AS sales_percentage

FROM genre_sales gs
CROSS JOIN total_sales ts
ORDER BY genre_revenue DESC;


-- Q10. Find customers who have purchased tracks from at least 3 different+ genres
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(DISTINCT g.genre_id) AS total_genres_purchased
FROM customer c
JOIN invoice i 
    ON c.customer_id = i.customer_id
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN genre g 
    ON t.genre_id = g.genre_id
GROUP BY 
    c.customer_id,
    customer_name
HAVING COUNT(DISTINCT g.genre_id) >= 3
ORDER BY total_genres_purchased DESC;


-- Q11. Rank genres based on their sales performance in the USA
SELECT 
    g.name AS genre_name,
    
    ROUND(
        SUM(il.unit_price * il.quantity),
        2
    ) AS total_sales,

    RANK() OVER(
        ORDER BY SUM(il.unit_price * il.quantity) DESC
    ) AS genre_rank

FROM invoice i
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN genre g 
    ON t.genre_id = g.genre_id

WHERE i.billing_country = 'USA'

GROUP BY g.name
ORDER BY total_sales DESC;

-- Q12. Identify customers who have not made a purchase in the last 3 months
WITH last_purchase AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        MAX(i.invoice_date) AS last_purchase_date
    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id
    GROUP BY 
        c.customer_id,
        customer_name
)

SELECT 
    customer_id,
    customer_name,
    last_purchase_date
FROM last_purchase
WHERE last_purchase_date < (
    SELECT DATE_SUB(MAX(invoice_date), INTERVAL 3 MONTH)
    FROM invoice
)
ORDER BY last_purchase_date;



- ------------------------------------------------------Subjective Questions---------------------------------------------------------

-- Q1.Recommend the three albums from the new record label that should be prioritised for advertising and promotion in the USA based on genre sales analysis


SELECT 
    al.title AS album_name,
    ar.name AS artist_name,
    g.name AS genre_name,
    
    ROUND(
        SUM(il.unit_price * il.quantity),
        2
    ) AS total_sales

FROM invoice i
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN album al 
    ON t.album_id = al.album_id
JOIN artist ar 
    ON al.artist_id = ar.artist_id
JOIN genre g 
    ON t.genre_id = g.genre_id

WHERE i.billing_country = 'USA'

GROUP BY 
    al.album_id,
    al.title,
    ar.name,
    g.name

ORDER BY total_sales DESC
LIMIT 3;



-- This query selects the top-selling album from each genre in the USA

WITH album_sales AS (
    SELECT 
        al.title AS album_name,
        ar.name AS artist_name,
        g.name AS genre_name,

        ROUND(
            SUM(il.unit_price * il.quantity),
            2
        ) AS total_sales,

        ROW_NUMBER() OVER(
            PARTITION BY g.name
            ORDER BY SUM(il.unit_price * il.quantity) DESC
        ) AS genre_rank

    FROM invoice i
    JOIN invoice_line il 
        ON i.invoice_id = il.invoice_id
    JOIN track t 
        ON il.track_id = t.track_id
    JOIN album al 
        ON t.album_id = al.album_id
    JOIN artist ar 
        ON al.artist_id = ar.artist_id
    JOIN genre g 
        ON t.genre_id = g.genre_id

    WHERE i.billing_country = 'USA'

    GROUP BY 
        al.album_id,
        al.title,
        ar.name,
        g.name
)

SELECT 
    album_name,
    artist_name,
    genre_name,
    total_sales
FROM album_sales
WHERE genre_rank = 1
ORDER BY total_sales DESC
LIMIT 3;


-- 2. Determine the top-selling genres in countries other than the USA and identify any commonalities or differences

WITH genre_sales AS (
    SELECT 
        i.billing_country AS country,
        g.name AS genre_name,

        ROUND(
            SUM(il.unit_price * il.quantity),
            2
        ) AS total_sales,

        ROW_NUMBER() OVER(
            PARTITION BY i.billing_country
            ORDER BY SUM(il.unit_price * il.quantity) DESC
        ) AS genre_rank

    FROM invoice i
    JOIN invoice_line il 
        ON i.invoice_id = il.invoice_id
    JOIN track t 
        ON il.track_id = t.track_id
    JOIN genre g 
        ON t.genre_id = g.genre_id

    WHERE i.billing_country <> 'USA'

    GROUP BY 
        i.billing_country,
        g.name
)

SELECT 
    country,
    genre_name,
    total_sales
FROM genre_sales
WHERE genre_rank = 1
ORDER BY total_sales DESC;


-- 3.Customer Purchasing Behavior Analysis: How do the purchasing habits (frequency, basket size, spending amount) of long-term customers differ from those of new customers? What insights can these patterns provide about customer loyalty and retention strategies?      

WITH customer_summary AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,

        COUNT(DISTINCT i.invoice_id) AS total_orders,

        ROUND(SUM(i.total), 2) AS total_spending,

        ROUND(AVG(i.total), 2) AS average_order_value,

        ROUND(AVG(il.quantity), 2) AS average_basket_size,

        MIN(i.invoice_date) AS first_purchase_date,
        MAX(i.invoice_date) AS last_purchase_date

    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id
    JOIN invoice_line il 
        ON i.invoice_id = il.invoice_id

    GROUP BY 
        c.customer_id,
        customer_name
)

SELECT *,
    
    CASE
        WHEN total_orders >= 5 THEN 'Long-Term Customer'
        ELSE 'New Customer'
    END AS customer_type

FROM customer_summary
ORDER BY total_spending DESC;


-- 4.Product Affinity Analysis: Which music genres, artists, or albums are frequently purchased together by customers? How can this information guide product recommendations and cross-selling initiatives?


SELECT 
    g1.name AS genre_1,
    g2.name AS genre_2,
    COUNT(*) AS purchase_frequency

FROM invoice_line il1

JOIN invoice_line il2
    ON il1.invoice_id = il2.invoice_id
    AND il1.track_id < il2.track_id

JOIN track t1
    ON il1.track_id = t1.track_id

JOIN track t2
    ON il2.track_id = t2.track_id

JOIN genre g1
    ON t1.genre_id = g1.genre_id

JOIN genre g2
    ON t2.genre_id = g2.genre_id

GROUP BY 
    g1.name,
    g2.name

ORDER BY purchase_frequency DESC;



-- 5.Regional Market Analysis: Do customer purchasing behaviors and churn rates vary across different geographic regions or store locations? How might these correlate with local demographic or economic factors?


-- Regional Purchasing Behavior Analysis

SELECT 
    billing_country,
    billing_city,

    COUNT(invoice_id) AS total_orders,

    ROUND(SUM(total), 2) AS total_revenue,

    ROUND(AVG(total), 2) AS average_order_value

FROM invoice

GROUP BY 
    billing_country,
    billing_city

ORDER BY total_revenue DESC;


-- Regional Churn Analysis

WITH last_purchase AS (
    SELECT 
        c.customer_id,
        c.country,
        MAX(i.invoice_date) AS last_purchase_date
    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id
    GROUP BY 
        c.customer_id,
        c.country
)

SELECT 
    country,

    COUNT(customer_id) AS total_customers,

    SUM(
        CASE
            WHEN last_purchase_date < (
                SELECT DATE_SUB(MAX(invoice_date), INTERVAL 3 MONTH)
                FROM invoice
            )
            THEN 1
            ELSE 0
        END
    ) AS churned_customers

FROM last_purchase

GROUP BY country
ORDER BY churned_customers DESC;


-- 6.Customer Risk Profiling: Based on customer profiles (age, gender, location, purchase history), which customer segments are more likely to churn or pose a higher risk of reduced spending? What factors contribute to this risk?

WITH customer_activity AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,

        COUNT(DISTINCT i.invoice_id) AS total_orders,

        ROUND(SUM(i.total), 2) AS total_spending,

        MAX(i.invoice_date) AS last_purchase_date

    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id

    GROUP BY 
        c.customer_id,
        customer_name,
        c.country
)

SELECT *,

    CASE
        WHEN total_orders <= 2 
             AND total_spending < 20
        THEN 'High Risk'

        WHEN total_orders <= 5
        THEN 'Medium Risk'

        ELSE 'Low Risk'
    END AS customer_risk_level

FROM customer_activity
ORDER BY total_spending ASC;




-- 7. Customer Lifetime Value Modeling: How can you leverage customer data (tenure, purchase history, engagement) to predict the lifetime value of different customer segments? This could inform targeted marketing and loyalty program strategies. 
--  you observe any common characteristics or purchase patterns among customers who have stopped purchasing?. 


WITH customer_clv AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,

        COUNT(DISTINCT i.invoice_id) AS total_orders,

        ROUND(SUM(i.total), 2) AS total_spending,

        ROUND(AVG(i.total), 2) AS average_order_value,

        MIN(i.invoice_date) AS first_purchase,

        MAX(i.invoice_date) AS last_purchase,

        DATEDIFF(
            MAX(i.invoice_date),
            MIN(i.invoice_date)
        ) AS customer_tenure_days

    FROM customer c
    JOIN invoice i 
        ON c.customer_id = i.customer_id

    GROUP BY 
        c.customer_id,
        customer_name,
        c.country
)

SELECT *,

    CASE
        WHEN total_spending >= 40 
             AND total_orders >= 5
        THEN 'High Value Customer'

        WHEN total_spending >= 20
        THEN 'Medium Value Customer'

        ELSE 'Low Value Customer'
    END AS customer_segment

FROM customer_clv
ORDER BY total_spending DESC;

-- 8.If data on promotional campaigns (discounts, events, email marketing) is available, how could you measure their impact on customer acquisition, retention, and overall sales?


-- Measuring Customer Acquisition Impac

SELECT 
    campaign_id,
    COUNT(DISTINCT customer_id) AS new_customers
FROM campaign_sales
WHERE first_purchase_flag = 'Yes'
GROUP BY campaign_id;


-- Measuring Customer Retention Impac


SELECT 
    customer_id,
    COUNT(invoice_id) AS repeat_purchases
FROM invoice
WHERE invoice_date > campaign_start_date
GROUP BY customer_id;



-- Measuring Overall Sales Impact

SELECT 
    campaign_id,

    ROUND(SUM(total), 2) AS campaign_sales,

    ROUND(AVG(total), 2) AS average_order_value

FROM invoice
GROUP BY campaign_id;


-- 10.How can you alter the "Albums" table to add a new column named "ReleaseYear" of type INTEGER to store the release year of each album?
ALTER TABLE album
ADD COLUMN ReleaseYear INTEGER;


-- 11.Chinook is interested in understanding the purchasing behavior of customers based on their geographical location. They want to know the average total amount spent by customers from each country, along with the number of customers and the average number of tracks purchased per customer. Write a SQL query to provide this information.


WITH customer_purchases AS (
    SELECT 
        c.customer_id,
        c.country,

        ROUND(SUM(i.total), 2) AS total_spent,

        SUM(il.quantity) AS total_tracks_purchased

    FROM customer c

    JOIN invoice i
        ON c.customer_id = i.customer_id

    JOIN invoice_line il
        ON i.invoice_id = il.invoice_id

    GROUP BY 
        c.customer_id,
        c.country
)

SELECT 
    country,

    COUNT(customer_id) AS number_of_customers,

    ROUND(AVG(total_spent), 2) AS average_amount_spent,

    ROUND(AVG(total_tracks_purchased), 2) AS average_tracks_per_customer

FROM customer_purchases

GROUP BY country

ORDER BY average_amount_spent DESC;