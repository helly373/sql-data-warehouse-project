
/*
===============================================================================
Silver Load: silver.crm_cust_info
===============================================================================

*/

-- ========================== crm_cust_info=======================================

INSERT INTO silver.crm_cust_info(
	cst_id,
	cst_key,
	cst_firstname,
	cst_lastname,
	cst_maritial_status,
	cst_gndr,
	cst_create_date
)
SELECT 
cst_id,
cst_key,
TRIM(cst_firstname) as cst_firstname,  -- Removes leading/trailing spaces.
Trim(cst_lastname) as cst_lastname,
-- Converts coded values to readable text; UPPER/TRIM make the match ignore case and spaces.
CASE WHEN UPPER(TRIM(cst_maritial_status)) = 'S' THEN 'Single'
	 WHEN UPPER(TRIM(cst_maritial_status)) = 'M' THEN 'Married'
	 ELSE 'n/a'
END cst_maritial_status,
CASE WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
	 WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
	 ELSE 'n/a'
END cst_gndr,
cst_create_date
FROM
(
	-- Inner query: numbers each customer's rows, newest first.
	-- ROW_NUMBER() is a window function: numbers rows 1, 2, 3... without removing any.
	-- PARTITION BY cst_id restarts the numbering for each customer.
	-- ORDER BY cst_create_date DESC gives 1 to the newest row, so flag_last = 1 is the latest record.
	SELECT
	*,
	ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) as flag_last
	FROM bronze.crm_cust_info
	where cst_id IS NOT NULL -- Rows without an ID can't be matched to a customer, so they are dropped.
)t							 -- t is a required alias for the inner query.	
WHERE flag_last =1;			 -- Keeps only the newest row per customer.


-- ========================== crm_prd_info =======================================

SELECT 
prd_id,
prd_key,
REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
prd_nm,
ISNULL(prd_cost, 0) AS prd_cost,
CASE UPPER(TRIM(prd_line)) 
	 WHEN 'M' THEN 'Mountain'
	 WHEN 'R' THEN 'Road'	
	 WHEN 'S' THEN 'Other Sales'
	 WHEN 'T' THEN 'Touring'
	 ELSE 'n/a'
END AS prd_line,
prd_start_dt,
prd_end_dt
FROM bronze.crm_prd_info;

