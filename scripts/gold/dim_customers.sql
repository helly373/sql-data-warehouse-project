/*
===============================================================================
View: gold.dim_customers
===============================================================================
Purpose:
    Customer dimension for the Gold layer. Combines CRM customer data with
    ERP birthdate, gender and country into one clean customer table.

Grain:
    One row per customer (cst_id).

Sources (Silver layer):
    silver.crm_cust_info   - main customer table (master source)
    silver.erp_cust_az12   - birthdate and backup gender   (joined on cst_key = cid)
    silver.erp_loc_a101    - country                       (joined on cst_key = cid)

Business rules:
    - customer_key is a surrogate key generated with ROW_NUMBER().
    - Gender: CRM is the master source. If CRM has no gender ('n/a'), the ERP
      value is used. If neither has one, the result is 'n/a'.
    - LEFT JOINs keep every CRM customer, even without a match in the ERP tables.

Usage:
    SELECT * FROM gold.dim_customers;
===============================================================================
*/

CREATE OR ALTER VIEW gold.dim_customers AS
SELECT 
	ROW_NUMBER() OVER (ORDER BY cst_id) AS customer_key, -- surrogate key
	ci.cst_id AS customer_id,
	ci.cst_key AS customer_number,
	ci.cst_firstname AS first_name,
	ci.cst_lastname AS last_name,
	la.cntry AS country,
	ci.cst_maritial_status AS maritial_Status,
		CASE WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr -- CRM is the Master for gender Info
		 ELSE COALESCE(ca.gen, 'n/a') -- looks through the list from left to right and returns the first value that is not NULL.
	END AS gender,
	ca.bdate AS birthdate,
	ci.cst_create_date AS create_date
FROM silver.crm_cust_info ci
LEFT JOIN silver.erp_cust_az12 ca
ON		  ci.cst_key = ca.cid
LEFT JOIN silver.erp_loc_a101 la
ON		  ci.cst_key = la.cid;


