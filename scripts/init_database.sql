/*
=============================================================
Create Database and Schemas
=============================================================
Purpose:
    Creates a new database named 'DataWarehouse' and three schemas
    for the Medallion architecture: bronze, silver , gold.

WARNING:
    If 'DataWarehouse' already exists, this script DROPS it and
    recreates it. ALL DATA IN IT WILL BE PERMANENTLY DELETED.
    Only run this on a practice/dev server. Back up first if unsure.

Layers:
    bronze = raw data, loaded as-is from source files
    silver = cleaned and standardized data
    gold   = business-ready data for reporting and analysis
=============================================================
*/

USE master;
GO 

--drops the database if already exists
IF EXISTS (SELECT 1 FROM sys.databases	WHERE name = 'DataWarehouse')
BEGIN
	ALTER DATABASE DataWarehouse SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
	DROP DATABASE DataWarehouse;
END;
GO 

--create the database
CREATE DATABASE DataWarehouse;
GO

--switch into the database
Use DataWarehouse;

--create the schemas
CREATE SCHEMA bronze;
GO

CREATE SCHEMA silver;
GO

CREATE SCHEMA gold;
GO

-- Verify, should return listed schemas
SELECT name AS scehma_name
FROM sys.schemas
WHERE name IN('bronze', 'silver', 'gold')
ORDER BY name;
GO