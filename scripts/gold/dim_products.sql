/*
===============================================================================
View: gold.dim_products
===============================================================================
Purpose:
    Product dimension for the Gold layer. Combines CRM product data with ERP
    category information into one clean product table.

Grain:
    One row per product (current version only).

Sources (Silver layer):
    silver.crm_prd_info      - product details (cost, product line, dates)
    silver.erp_px_cat_g1v2   - category, subcategory, maintenance (joined on cat_id = id)

Business rules:
    - Only the current version of each product is kept (end date IS NULL).
      Historical versions (old prices) are filtered out.
    - product_key is a surrogate key generated with ROW_NUMBER(), ordered by
      start date and product number.
    - LEFT JOIN keeps every product, even if its category is missing in the ERP table.

Usage:
    SELECT * FROM gold.dim_products;
============================================================================================
*/

CREATE OR ALTER VIEW gold.dim_products AS
SELECT 
	ROW_NUMBER() OVER (ORDER BY pn.prd_start_dt, pn.prd_key) AS product_key,
	pn.prd_id AS product_id,
	pn.prd_key AS product_number,
	pn.prd_nm AS product_name,
	pn.cat_id AS category_id,
	pc.cat AS category,
	pc.subcat AS subcategory,
	pc.maintenance,
	pn.prd_cost AS cost, 
	pn.prd_line AS product_line,
	pn.prd_start_dt AS start_date
FROM silver.crm_prd_info pn
LEFT JOIN silver.erp_px_cat_g1v2 pc
ON pn.cat_id = pc.id
WHERE prd_end_dt IS NULL; -- FILTER OUT ALL HISTORICAL DATA
