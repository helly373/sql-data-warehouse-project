/*
Purpose: Loads raw CSV data from the CRM and ERP source files into the bronze tables.
Usage:   EXEC bronze.load_bronze;   (run this separately; creating the procedure does not run it)
Warning: Every run TRUNCATES each bronze table first, so existing rows are replaced, not appended.
*/

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN
	-- Variables used to time each table load.
	DECLARE @start_time DATETIME2, @end_time DATETIME2;

	-- Any error inside TRY jumps to the CATCH block at the bottom instead of failing silently.
	BEGIN TRY
		PRINT '===============================================================================';
		PRINT 'LOADING BRONZE LAYER';
		PRINT '===============================================================================';

		PRINT '----------------------------------------------------------------------------';
		PRINT 'Loading CRM Tables';
		PRINT '----------------------------------------------------------------------------';
	
			PRINT '>> Truncating Table: bronze.crm_cust_info';
			PRINT '>> Inserting data into: bronze.crm_cust_info';
				
				-- Start the timer, empty the table, then reload it from the CSV.
				SET @start_time = SYSDATETIME();
				TRUNCATE TABLE bronze.crm_cust_info;

				-- FIRSTROW = 2 skips the header row; TABLOCK locks the table for a faster load.
				BULK INSERT bronze.crm_cust_info
				FROM 'D:\Data Analysis\sql-data-warehouse-project\datasets\source_crm\cust_info.csv'
				WITH(
					FIRSTROW = 2,
					FIELDTERMINATOR = ',',
					TABLOCK
				);
				SET @end_time = SYSDATETIME();
				
				PRINT '>>> Load Duration: ' + CAST (DATEDIFF(millisecond, @start_time, @end_time) AS NVARCHAR) + ' milliseconds';
				PRINT '-------------------------------------'; 
			
			-- The same truncate-and-load pattern repeats for each remaining table below.
			PRINT '>> Truncating Table: bronze.crm_prd_info';
			PRINT '>> Inserting data into: bronze.crm_prd_info';

				SET @start_time = SYSDATETIME();
				TRUNCATE TABLE bronze.crm_prd_info;
				BULK INSERT bronze.crm_prd_info
				FROM 'D:\Data Analysis\sql-data-warehouse-project\datasets\source_crm\prd_info.csv'
				WITH(
					FIRSTROW = 2,
					FIELDTERMINATOR = ',',
					TABLOCK
				);
				SET @end_time = SYSDATETIME();
				
				PRINT '>>> Load Duration: ' + CAST (DATEDIFF(millisecond, @start_time, @end_time) AS NVARCHAR) + ' milliseconds';
				PRINT '-------------------------------------'; 

			PRINT '>> Truncating Table: bronze.crm_sales_details';
			PRINT '>> Inserting data into: bronze.crm_sales_details';

				SET @start_time = SYSDATETIME();
				TRUNCATE TABLE bronze.crm_sales_details;
				BULK INSERT bronze.crm_sales_details
				FROM 'D:\Data Analysis\sql-data-warehouse-project\datasets\source_crm\sales_details.csv'
				WITH(
					FIRSTROW = 2,
					FIELDTERMINATOR = ',',
					TABLOCK
				);

				SET @end_time = SYSDATETIME();
				
				PRINT '>>> Load Duration: ' + CAST (DATEDIFF(millisecond, @start_time, @end_time) AS NVARCHAR) + ' milliseconds';
				PRINT '-------------------------------------'; 

			PRINT '----------------------------------------------------------------------------';
			PRINT 'Loading ERP Tables';
			PRINT '----------------------------------------------------------------------------';

			PRINT '>> Truncating Table: bronze.erp_cust_az12';
			PRINT '>> Inserting data into: bronze.erp_cust_az12';
				
				SET @start_time = SYSDATETIME();

				TRUNCATE TABLE bronze.erp_cust_az12;
				BULK INSERT bronze.erp_cust_az12
				FROM 'D:\Data Analysis\sql-data-warehouse-project\datasets\source_erp\cust_az12.csv'
				WITH(
					FIRSTROW = 2,
					FIELDTERMINATOR = ',',
					TABLOCK
				);
				SET @end_time = SYSDATETIME();
				
				PRINT '>>> Load Duration: ' + CAST (DATEDIFF(millisecond, @start_time, @end_time) AS NVARCHAR) + ' milliseconds';
				PRINT '-------------------------------------'; 

			PRINT '>> Truncating Table: bronze.erp_loc_a101';
			PRINT '>> Inserting data into: bronze.erp_loc_a101';
				
				SET @start_time = SYSDATETIME();

				TRUNCATE TABLE bronze.erp_loc_a101;
				BULK INSERT bronze.erp_loc_a101
				FROM 'D:\Data Analysis\sql-data-warehouse-project\datasets\source_erp\loc_a101.csv'
				WITH(
					FIRSTROW = 2,
					FIELDTERMINATOR = ',',
					TABLOCK
				);

				SET @end_time = SYSDATETIME();
				
				PRINT '>>> Load Duration: ' + CAST (DATEDIFF(millisecond, @start_time, @end_time) AS NVARCHAR) + ' milliseconds';
				PRINT '-------------------------------------'; 

			PRINT '>> Truncating Table: bronze.erp_px_cat_g1v2';
			PRINT '>> Inserting data into: bronze.erp_px_cat_g1v2';
				
				SET @start_time = SYSDATETIME();

				TRUNCATE TABLE bronze.erp_px_cat_g1v2;
				BULK INSERT bronze.erp_px_cat_g1v2
				FROM 'D:\Data Analysis\sql-data-warehouse-project\datasets\source_erp\px_cat_g1v2.csv'
				WITH(
					FIRSTROW = 2,
					FIELDTERMINATOR = ',',
					TABLOCK
				);

				SET @end_time = SYSDATETIME();
				
				PRINT '>>> Load Duration: ' + CAST (DATEDIFF(millisecond, @start_time, @end_time) AS NVARCHAR) + ' milliseconds';
				PRINT '-------------------------------------'; 

	END TRY
	BEGIN CATCH
	-- If any load fails, this prints what went wrong; tables loaded before the failure stay loaded.
		PRINT '====================================================================================';
		PRINT 'ERROR OCCURED DURING LOADING BRONZE LAYER';
		PRINT 'Error Message: ' + ERROR_MESSAGE();
		PRINT 'Error Number: ' + CAST (ERROR_NUMBER() AS NVARCHAR);
		PRINT 'Error State: ' + CAST (ERROR_STATE() AS NVARCHAR);
		PRINT '====================================================================================';
	END CATCH
END 