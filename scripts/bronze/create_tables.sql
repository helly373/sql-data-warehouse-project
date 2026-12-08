/*
===============================================================================
DDL Script: Create Bronze Tables
===============================================================================
Purpose:
    Creates the tables in the 'bronze' schema, which hold raw data loaded
    as-is from the source CSV files (no cleaning or transformation).

Notes:
    - Run this after init_database.sql, since the 'bronze' schema must exist first.
    - Column order and types must match the CSV files, because BULK INSERT loads by position.

===============================================================================
*/

-- ======================== CRM tables (customer relationship system) ========================

-- Master data: one row per customer.
IF OBJECT_ID('bronze.crm_cust_info','U') IS NOT NULL  --- 'U' = user table; drop it first so the script can re-run.
	DROP TABLE bronze.crm_cust_info;
CREATE TABLE bronze.crm_cust_info(
	 cst_id INT,
	 cst_key NVARCHAR(50),
	 cst_firstname NVARCHAR(50),
	 cst_lastname NVARCHAR(50),
	 cst_maritial_status NVARCHAR(50),
	 cst_gndr NVARCHAR(50),
	 cst_create_date DATE 
);

-- Master data: one row per product version, with start and end dates.
IF OBJECT_ID('bronze.crm_prd_info','U') IS NOT NULL
	DROP TABLE bronze.crm_prd_info;
CREATE TABLE bronze.crm_prd_info(
	prd_id INT,
	prd_key NVARCHAR(50),
	prd_nm NVARCHAR(50),
	prd_cost INT,
	prd_line NVARCHAR(50),
	prd_start_dt DATETIME,
	prd_end_dt DATETIME
);

-- Transactional data: one row per order line, linked to products and customers by key.
IF OBJECT_ID('bronze.crm_sales_details','U') IS NOT NULL
	DROP TABLE bronze.crm_sales_details;
CREATE TABLE bronze.crm_sales_details(
	sls_ord_num NVARCHAR(50),
	sls_prd_key NVARCHAR(50),
	sls_cust_id INT,
	sls_order_dt INT,
	sls_ship_dt INT,
	sls_due_dt INT,
	sls_sales INT,
	sls_quantity INT,
	sls_price INT
);

-- ======================== ERP tables (enterprise resource planning system) ========================

-- Extra customer details (birth date, gender), joined to CRM customers via cid.
IF OBJECT_ID('bronze.erp_cust_az12','U') IS NOT NULL
	DROP TABLE bronze.erp_cust_az12;
CREATE TABLE bronze.erp_cust_az12(
	cid NVARCHAR(50),
	bdate DATE,
	gen NVARCHAR(50)
);

-- Customer country, joined to CRM customers via cid.
IF OBJECT_ID('bronze.erp_loc_a101','U') IS NOT NULL
	DROP TABLE bronze.erp_loc_a101;
CREATE TABLE bronze.erp_loc_a101(
	cid NVARCHAR(50),
	cntry NVARCHAR(50)
);

-- Reference data: product category lookup, joined to products via id.
IF OBJECT_ID('bronze.erp_px_cat_g1v2','U') IS NOT NULL
	DROP TABLE bronze.erp_px_cat_g1v2;
CREATE TABLE bronze.erp_px_cat_g1v2(
	id NVARCHAR(50),
	cat NVARCHAR(50),
	subcat NVARCHAR(50),
	maintenance NVARCHAR(50)
);



