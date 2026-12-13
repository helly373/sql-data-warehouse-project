/*
===============================================================================
Quality Checks: Silver Layer
===============================================================================
Purpose:
    Validates the silver tables after loading: duplicates, NULL keys,
    unwanted spaces, inconsistent values, and invalid dates.

Usage:
    Run after EXEC silver.load_silver;
    Any query marked "Expectation: No Result" should return zero rows.
    Investigate and fix the transformation if one returns rows.
===============================================================================
*/

SELECT * FROM silver.crm_cust_info;

-- Check for NULLS or Duplicates in Primary Key
-- Expectation: No Result 

SELECT 
cst_id,
COUNT(*)
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id is NULL;

-- Check for unwanted spaces 
-- If the original value is not equal to the same value after trimming, it means there are spaces.
SELECT cst_lastname
FROM silver.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname);

SELECT cst_firstname
FROM silver.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname);

-- Data Standardization & Consistency
SELECT DISTINCT cst_gndr 
FROM silver.crm_cust_info;
-- DISTINCT: returns each unique value (or row combination) only once.

SELECT DISTINCT cst_maritial_status 
FROM silver.crm_cust_info;


-- crm_prd_info (bronze)

SELECT * FROM bronze.crm_prd_info;

SELECT 
prd_id,
COUNT(*)
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

SELECT prd_nm
FROM bronze.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

SELECT prd_cost
FROM bronze.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

SELECT DISTINCT prd_line 
FROM bronze.crm_prd_info;

-- check for invalid data order 
-- end date must not be earlier than the start date
SELECT * 
FROM bronze.crm_prd_info
WHERE prd_end_dt < prd_start_dt;

-- changing end date for couple products 
SELECT 
prd_id, prd_key, prd_nm, prd_cost, prd_line,prd_start_dt,
LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)-1 AS prd_end_dt_test
FROM bronze.crm_prd_info
WHERE prd_key IN ('AC-HE-HL-U509-R','AC-HE-HL-U509');


-- crm_prd_info (silver)

SELECT * FROM silver.crm_prd_info;

-- Expectation: No Result
SELECT 
prd_id,
COUNT(*)
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

SELECT prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

SELECT DISTINCT prd_line 
FROM silver.crm_prd_info;

SELECT * 
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt;

-- each product should have only one current row (no end date)
SELECT prd_key, COUNT(*)
FROM silver.crm_prd_info
WHERE prd_end_dt IS NULL
GROUP BY prd_key
HAVING COUNT(*) > 1;


-- crm_sales_details (bronze)

-- check for invalid dates
SELECT
sls_order_dt
FROM bronze.crm_sales_details
WHERE sls_order_dt IS NULL
OR sls_order_dt <= 0 
OR LEN(sls_order_dt) != 8
OR sls_order_dt > 20500101
OR sls_order_dt < 19000101;

SELECT
sls_ship_dt
FROM bronze.crm_sales_details
WHERE sls_ship_dt IS NULL
OR sls_ship_dt <= 0 
OR LEN(sls_ship_dt) != 8
OR sls_ship_dt > 20500101
OR sls_ship_dt < 19000101;

SELECT
sls_due_dt
FROM bronze.crm_sales_details
WHERE sls_due_dt IS NULL
OR sls_due_dt <= 0 
OR LEN(sls_due_dt) != 8
OR sls_due_dt > 20500101
OR sls_due_dt < 19000101;

-- Check for Invalid data Orders
SELECT 
sls_order_dt
FROM bronze.crm_sales_details
WHERE sls_order_dt > sls_due_dt OR sls_order_dt > sls_ship_dt;

-- Check Data Consistency: Between Sales, Quantity and Price 
-- >> Sales =  Quantity * Price
-- >> Values must not be NULL, zero OR negative

SELECT DISTINCT
CASE WHEN sls_sales IS NULL OR sls_sales <=0 OR sls_sales != sls_quantity * ABS(sls_price)
		THEN sls_quantity * ABS(sls_price)
	ELSE sls_sales
END AS sls_sales,
sls_quantity,
CASE WHEN sls_price IS NULL OR sls_price <= 0
		THEN sls_sales/NULLIF(sls_quantity, 0)
	ELSE sls_price
END AS sls_price
FROM bronze.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
ORDER BY sls_sales , sls_quantity, sls_price;

-- for silver layer
SELECT DISTINCT
sls_sales,
sls_quantity,
sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
ORDER BY sls_sales , sls_quantity, sls_price;


select * from silver.crm_sales_details;

-- erp_cust_az12 (bronze)

-- some cid values start with 'NAS', remove it so cid matches cst_key in crm_cust_info
SELECT 
cid AS old_cid,
CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
	ELSE cid
END cid,
bdate,
gen
FROM bronze.erp_cust_az12;

-- every cleaned cid should exist in the crm customer table
-- Expectation: No Result
SELECT cid
FROM bronze.erp_cust_az12
WHERE CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid)) ELSE cid END
NOT IN (SELECT cst_key FROM silver.crm_cust_info);

-- erp_cust_az12 (silver)

-- check for out of range birthdates (too old or in the future)
-- Expectation: No Result
SELECT DISTINCT
bdate 
FROM silver.erp_cust_az12
WHERE bdate < '1924-01-01' OR bdate> GETDATE();

--Data Standardization & Consistency
-- Expectation: Male, Female, n/a
SELECT DISTINCT
gen
FROM silver.erp_cust_az12;

SELECT * FROM silver.erp_cust_az12;


-- erp_loc_a101 (bronze)

-- cid has a '-' (e.g. AW-00011000), cst_key doesn't, so remove it before matching
-- Expectation: No Result
SELECT 
cid, 
cntry
FROM bronze.erp_loc_a101
WHERE REPLACE(cid, '-','') NOT IN
(SELECT cst_key from silver.crm_cust_info);

-- Data Standardization & Consistency
-- look for inconsistent country names/codes, blanks and NULLs
SELECT DISTINCT cntry
FROM bronze.erp_loc_a101
ORDER BY cntry;


-- erp_px_cat_g1v2 (bronze)

SELECT 
id,
cat,
subcat,
maintenance
FROM bronze.erp_px_cat_g1v2;

-- unwanted spaces
-- Expectation: No Result
SELECT * 
FROM bronze.erp_px_cat_g1v2
WHERE cat != TRIM(cat) OR subcat != TRIM(subcat) OR maintenance != TRIM(maintenance);

-- Data Standardization & Consistency
-- check for spelling differences / inconsistent values
SELECT DISTINCT cat, subcat, maintenance
from bronze.erp_px_cat_g1v2;

-- every cat_id in the product table should exist here
-- Expectation: No Result
SELECT DISTINCT cat_id
FROM silver.crm_prd_info
WHERE cat_id NOT IN (SELECT id FROM bronze.erp_px_cat_g1v2);

-- erp_px_cat_g1v2 (silver)

SELECT * FROM silver.erp_px_cat_g1v2;