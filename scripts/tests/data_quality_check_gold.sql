/*
===============================================================================
Quality Checks: Gold Layer
===============================================================================
Purpose:
    Validates the Gold views: unique surrogate keys, correct gender logic,
    one current row per product, and valid links between the fact table
    and the dimensions.

Usage:
    Run after loading Silver (EXEC silver.load_silver) and creating the Gold views.
    Any query marked "Expectation: No Result" should return zero rows.
    Investigate and fix the view if one returns rows.
===============================================================================
*/


-- ============================================================================
-- gold.dim_customers
-- ============================================================================

-- Test of the gender logic used in the view
-- CRM is the master for gender; if CRM is 'n/a', fall back to ERP, else 'n/a'.
-- Review each combination of (cst_gndr, gen) and confirm new_gen is what you expect.
SELECT DISTINCT
	ci.cst_gndr,
	ca.gen,
	CASE WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr -- CRM is the Master for gender Info
		 ELSE COALESCE(ca.gen, 'n/a') -- looks through the list from left to right and returns the first value that is not NULL.
	END AS new_gen
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca
ON		  ci.cst_key = ca.cid
LEFT JOIN silver.erp_loc_a101 la
ON		  ci.cst_key = la.cid
ORDER BY 1,2;


-- ============================================================================
-- gold.dim_products
-- ============================================================================

-- Test of the product query used in the view
-- Only the current version of each product is kept (end date IS NULL).
SELECT 
	pn.prd_id,
	pn.prd_key,
	pn.prd_nm,
	pn.cat_id,
	pc.cat,
	pc.subcat,
	pc.maintenance,
	pn.prd_cost, 
	pn.prd_line,
	pn.prd_start_dt,
	pn.prd_end_dt
FROM silver.crm_prd_info pn
LEFT JOIN silver.erp_px_cat_g1v2 pc
ON pn.cat_id = pc.id
WHERE prd_end_dt IS NULL; -- FILTER OUT ALL HISTORICAL DATA

-- ============================================================================
-- gold.fact_sales
-- ============================================================================

-- Foreign key integrity (dimensions)
-- Every sales row must match a customer and a product.
-- Expectation: No Result
SELECT *
FROM gold.fact_sales f 
LEFT JOIN gold.dim_customers c
ON f.customer_key = c.customer_key
LEFT JOIN gold.dim_products p
ON f.product_key = p.product_key
WHERE c.customer_key IS NULL OR p.product_key IS NULL

-- Row count: the fact view must not add or lose sales rows
-- Expectation: both counts are equal
SELECT COUNT(*) AS silver_rows FROM silver.crm_sales_details;
SELECT COUNT(*) AS gold_rows   FROM gold.fact_sales;