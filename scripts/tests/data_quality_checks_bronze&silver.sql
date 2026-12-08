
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

-- Data Standardization & Consistency
SELECT DISTINCT cst_gndr 
FROM silver.crm_cust_info;
-- DISTINCT: returns each unique value (or row combination) only once.

SELECT DISTINCT cst_maritial_status 
FROM silver.crm_cust_info;


-- cust_prd_info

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
WHERE prd_end_dt < prd_start_dt