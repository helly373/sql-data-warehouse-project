/*
===============================================================================
Silver Layer Load: Bronze -> Silver
===============================================================================
Purpose:
    Loads the Silver tables from the Bronze tables. Data is cleaned and
    standardised on the way: duplicates removed, text trimmed, coded values
    turned into readable ones, and dates converted to proper DATE types.

Source -> Target:
    CRM system
        bronze.crm_cust_info      -> silver.crm_cust_info
        bronze.crm_prd_info       -> silver.crm_prd_info
        bronze.crm_sales_details  -> silver.crm_sales_details
    ERP system
        bronze.erp_cust_az12      -> silver.erp_cust_az12
        bronze.erp_loc_a101       -> silver.erp_loc_a101
        bronze.erp_px_cat_g1v2    -> silver.erp_px_cat_g1v2

Usage:
    Run the script top to bottom. Each Silver table is truncated before it is
    loaded, so the script can be re-run safely. Afterwards, run the Silver
    quality checks script to validate the result.

Conventions:
    - Missing or unknown text values are replaced with 'n/a'.
    - Missing dates stay NULL.
===============================================================================
*/


CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
	DECLARE @start_time DATETIME,
	        @end_time DATETIME,
	        @batch_start_time DATETIME,
	        @batch_end_time DATETIME,
	        @rows INT;

	BEGIN TRY
		SET @batch_start_time = GETDATE();

		PRINT '================================================';
		PRINT 'Loading Silver Layer';
		PRINT '================================================';

		PRINT '------------------------------------------------';
		PRINT 'Loading CRM Tables';
		PRINT '------------------------------------------------';

		-- ============================================================================
		-- 1. silver.crm_cust_info
		-- ----------------------------------------------------------------------------
		-- Rules:
		--   * Rows without a customer ID are dropped.
		--   * One row per customer: the most recent record (latest create date) is kept.
		--   * First and last names are trimmed.
		--   * Marital status (S/M) and gender (F/M) are converted to readable text.
		-- ============================================================================
		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: silver.crm_cust_info';
		TRUNCATE TABLE silver.crm_cust_info;

		PRINT '>> Inserting Data Into: silver.crm_cust_info';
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
			CASE 
				WHEN UPPER(TRIM(cst_maritial_status)) = 'S' THEN 'Single'
				WHEN UPPER(TRIM(cst_maritial_status)) = 'M' THEN 'Married'
				ELSE 'n/a'
			END cst_maritial_status,
			CASE 
				WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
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
				ROW_NUMBER() OVER (
									PARTITION BY cst_id ORDER BY cst_create_date DESC
								  ) as flag_last
				FROM bronze.crm_cust_info
				where cst_id IS NOT NULL -- Rows without an ID can't be matched to a customer, so they are dropped.
		)t							 -- t is a required alias for the inner query.	
		WHERE flag_last =1;			 -- Keeps only the newest row per customer.


		SET @rows = @@ROWCOUNT;   -- read right after the INSERT, other statements reset it
		SET @end_time = GETDATE();
		PRINT '>> Rows Loaded: ' + CAST(@rows AS NVARCHAR);
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(MILLISECOND, @start_time, @end_time) AS NVARCHAR) + ' ms';
		PRINT '>> -------------';

		-- ============================================================================
		-- 2. silver.crm_prd_info
		-- ----------------------------------------------------------------------------
		-- Rules:
		--   * prd_key is split into two columns:
		--       cat_id  = first 5 characters, '-' replaced by '_'  (e.g. 'AC-HE' -> 'AC_HE')
		--       prd_key = the rest of the key                      (e.g. 'AC-HE-HL-U509-R' -> 'HL-U509-R')
		--   * Missing cost is set to 0.
		--   * Product line codes (M/R/S/T) are converted to readable names.
		--   * Dates are cast to DATE (time part removed).
		--   * End date is rebuilt: the day before the next version of the same product
		--     starts. The latest version has no end date (NULL = current).
		-- ============================================================================
		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: silver.crm_prd_info';
		
		TRUNCATE TABLE silver.crm_prd_info;

		PRINT '>> Inserting Data Into: silver.crm_prd_info';
		INSERT INTO silver.crm_prd_info (
			prd_id,
			cat_id,
			prd_key,
			prd_nm,
			prd_cost,
			prd_line,
			prd_start_dt,
			prd_end_dt
		)
		SELECT 
			prd_id,
			REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
			SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
			prd_nm,
			ISNULL(prd_cost, 0) AS prd_cost, -- Replace missing costs (NULL) with 0
			CASE UPPER(
						TRIM(prd_line)
					  )	
						WHEN 'M' THEN 'Mountain'
						WHEN 'R' THEN 'Road'	
						WHEN 'S' THEN 'Other Sales'
						WHEN 'T' THEN 'Touring'
					ELSE 'n/a'			
			END AS prd_line,

			CAST(prd_start_dt AS DATE) AS prd_start_dt,  

				-- End date: the day before the next version of the same product starts
				-- PARTITION BY prd_key -> look only at rows of the same product
				-- ORDER BY prd_start_dt -> put each product's history in date order
				-- LEAD(...) -> next row's start date; "-1" -> subtract one day
				-- The latest version has no next row, so its end date is NULL (current)
			CAST(
					LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)-1 AS DATE
				) AS prd_end_dt
		FROM bronze.crm_prd_info;

		SET @rows = @@ROWCOUNT;
		SET @end_time = GETDATE();
		PRINT '>> Rows Loaded: ' + CAST(@rows AS NVARCHAR);
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(MILLISECOND, @start_time, @end_time) AS NVARCHAR) + ' ms';
		PRINT '>> -------------';

		-- ============================================================================
		-- 3. silver.crm_sales_details
		-- ----------------------------------------------------------------------------
		-- Rules:
		--   * Dates are stored in Bronze as integers (YYYYMMDD). A value of 0 or one
		--     that is not 8 digits long becomes NULL; everything else is converted to DATE.
		--   * Sales: if missing, zero/negative, or not equal to quantity * price,
		--     it is recalculated as quantity * ABS(price).
		--   * Price: if missing or zero/negative, it is derived as sales / quantity
		--     (NULLIF avoids a divide-by-zero error).
		-- ============================================================================
		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: silver.crm_sales_details';
		TRUNCATE TABLE silver.crm_sales_details;

		PRINT '>> Inserting Data Into: silver.crm_sales_details';
		INSERT INTO silver.crm_sales_details(
			sls_ord_num,
			sls_prd_key,
			sls_cust_id,
			sls_order_dt,
			sls_ship_dt,
			sls_due_dt,
			sls_sales,
			sls_quantity,
			sls_price
		)
		SELECT 
			sls_ord_num,
			sls_prd_key,
			sls_cust_id,
			CASE WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
				ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
			END AS sls_order_dt,
			CASE WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
				ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
			END AS sls_ship_dt,
			CASE WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
				ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
			END AS sls_due_dt,
			CASE WHEN sls_sales IS NULL OR sls_sales <=0 OR sls_sales != sls_quantity * ABS(sls_price)
					THEN sls_quantity * ABS(sls_price)
				ELSE sls_sales
			END AS sls_sales,
			sls_quantity,
			CASE WHEN sls_price IS NULL OR sls_price <= 0
					THEN sls_sales/NULLIF(sls_quantity, 0)
				ELSE sls_price
			END AS sls_price
		FROM bronze.crm_sales_details;

		SET @rows = @@ROWCOUNT;
		SET @end_time = GETDATE();
		PRINT '>> Rows Loaded: ' + CAST(@rows AS NVARCHAR);
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(MILLISECOND, @start_time, @end_time) AS NVARCHAR) + ' ms';
		PRINT '>> -------------';

		PRINT '------------------------------------------------';
		PRINT 'Loading ERP Tables';
		PRINT '------------------------------------------------';

		-- ============================================================================
		-- 4. silver.erp_cust_az12
		-- ----------------------------------------------------------------------------
		-- Rules:
		--   * The 'NAS' prefix is removed from cid so it matches cst_key in crm_cust_info.
		--   * Birthdates in the future are set to NULL.
		--   * Gender values (F/FEMALE, M/MALE) are standardised; anything else is 'n/a'.
		-- ============================================================================
		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: silver.erp_cust_az12';
		TRUNCATE TABLE silver.erp_cust_az12;

		PRINT '>> Inserting Data Into: silver.erp_cust_az12';
		INSERT INTO silver.erp_cust_az12 (
			cid,
			bdate,
			gen
		)
		SELECT 
			CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
				ELSE cid
			END cid,
			CASE WHEN bdate > GETDATE() THEN NULL
				ELSE bdate
			END AS bdate,
			CASE WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
				 WHEN UPPER(TRIM(gen)) IN ('M', 'MALE') THEN 'Male'
				 ELSE 'n/a'
			END AS gen
		FROM bronze.erp_cust_az12;

		SET @rows = @@ROWCOUNT;
		SET @end_time = GETDATE();
		PRINT '>> Rows Loaded: ' + CAST(@rows AS NVARCHAR);
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(MILLISECOND, @start_time, @end_time) AS NVARCHAR) + ' ms';
		PRINT '>> -------------';

		-- ============================================================================
		-- 5. silver.erp_loc_a101
		-- ----------------------------------------------------------------------------
		-- Rules:
		--   * '-' is removed from cid so it matches cst_key in crm_cust_info.
		--   * Country codes are converted to full names (DE -> Germany, US/USA -> United States).
		--   * Blank or missing countries become 'n/a'; other values are only trimmed.
		-- ============================================================================
		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: silver.erp_loc_a101';
		TRUNCATE TABLE silver.erp_loc_a101;

		PRINT '>> Inserting Data Into: silver.erp_loc_a101';
		INSERT INTO silver.erp_loc_a101(
			cid,
			cntry
		)
		SELECT 
			REPLACE(cid, '-', '') cid,
			CASE WHEN TRIM(cntry) = 'DE' THEN 'Germany'
				 WHEN TRIM(cntry) in ('US', 'USA') THEN 'United States'
				 WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
				 ELSE TRIM(cntry)
			END AS cntry
		FROM bronze.erp_loc_a101;

		SET @rows = @@ROWCOUNT;
		SET @end_time = GETDATE();
		PRINT '>> Rows Loaded: ' + CAST(@rows AS NVARCHAR);
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(MILLISECOND, @start_time, @end_time) AS NVARCHAR) + ' ms';
		PRINT '>> -------------';

		-- ============================================================================
		-- 6. silver.erp_px_cat_g1v2
		-- ----------------------------------------------------------------------------
		-- Rules:
		--   * No transformation needed; the data is already clean. Loaded as is.
		-- ============================================================================
		SET @start_time = GETDATE();
		PRINT '>> Truncating Table: silver.erp_px_cat_g1v2';
		TRUNCATE TABLE silver.erp_px_cat_g1v2;

		PRINT '>> Inserting Data Into: silver.erp_px_cat_g1v2';
		INSERT INTO silver.erp_px_cat_g1v2(
			id,
			cat,
			subcat,
			maintenance
		)
		SELECT 
			id,
			cat,
			subcat,
			maintenance
		FROM bronze.erp_px_cat_g1v2;

		SET @rows = @@ROWCOUNT;
		SET @end_time = GETDATE();
		PRINT '>> Rows Loaded: ' + CAST(@rows AS NVARCHAR);
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(MILLISECOND, @start_time, @end_time) AS NVARCHAR) + ' ms';
		PRINT '>> -------------';


			SET @batch_end_time = GETDATE();
		PRINT '================================================';
		PRINT 'Loading Silver Layer is Completed';
		PRINT '   - Total Load Duration: ' + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR) + ' seconds';
		PRINT '================================================';
	END TRY
	BEGIN CATCH
		PRINT '================================================';
		PRINT 'ERROR OCCURRED DURING LOADING SILVER LAYER';
		PRINT 'Error Message: ' + ERROR_MESSAGE();
		PRINT 'Error Number : ' + CAST(ERROR_NUMBER() AS NVARCHAR);
		PRINT 'Error State  : ' + CAST(ERROR_STATE() AS NVARCHAR);
		PRINT 'Error Line   : ' + CAST(ERROR_LINE() AS NVARCHAR);
		PRINT '================================================';
	END CATCH
END;
GO

-- Run the load
EXEC silver.load_silver;