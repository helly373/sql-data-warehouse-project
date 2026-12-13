# SQL Data Warehouse Project

A data warehouse built in SQL Server that turns raw CRM and ERP sales exports into a clean, analytics-ready star schema, using the Medallion architecture (Bronze → Silver → Gold).

## What it does

Six CSV files from two source systems (a CRM and an ERP) are loaded as-is, cleaned and standardised, then reshaped into three business-friendly views that a BI tool or an analyst can query directly.

| Layer | Holds | Objects | What happens here |
|---|---|---|---|
| **Bronze** | Raw data, exactly as it came from the CSVs | Tables | Nothing — straight `BULK INSERT` |
| **Silver** | Cleaned, standardised data | Tables | Deduplication, trimming, code → label mapping, date fixes, derived columns |
| **Gold** | Business-ready star schema | Views | Joins the two systems together, applies business rules |

![Data Architecture](docs/Diagrams/Data%20Architecture.jpg)

### The Gold star schema

- `gold.dim_customers` — one row per customer (CRM details + ERP birthdate, gender, country)
- `gold.dim_products` — one row per current product (CRM product + ERP category)
- `gold.fact_sales` — one row per sales order line, joined to both dimensions by surrogate key

Full column-by-column definitions are in [`docs/data_catalog.md`](docs/data_catalog.md).

## Repository structure

```
├── scripts/
│   ├── init_database.sql              # Creates the DataWarehouse DB + bronze/silver/gold schemas
│   ├── bronze/
│   │   ├── create_tables.sql          # DDL for the raw tables
│   │   └── load_data.sql              # bronze.load_bronze — BULK INSERT from the CSVs
│   ├── silver/
│   │   ├── create_tables.sql          # DDL for the cleaned tables
│   │   └── transform_data.sql         # silver.load_silver — all cleaning logic
│   ├── gold/
│   │   ├── dim_customers.sql          # Views making up the star schema
│   │   ├── dim_products.sql
│   │   └── fact_sales.sql
│   └── tests/                         # Data quality checks per layer
├── docs/
│   ├── data_catalog.md                # Gold layer column reference
│   ├── Diagrams/                      # Architecture, data flow, integration, data model (JPG)
│   └── source/                        # Editable draw.io files for those diagrams
└── LICENSE
```

The source CSVs are not committed — see below.

## How to run

You need SQL Server (Express is fine) and SSMS.

1. Put the six CSVs in a folder SQL Server can read, in two subfolders: `source_crm/` (`cust_info.csv`, `prd_info.csv`, `sales_details.csv`) and `source_erp/` (`cust_az12.csv`, `loc_a101.csv`, `px_cat_g1v2.csv`).
2. Update the file paths inside `scripts/bronze/load_data.sql` to match that folder.
3. Run the scripts in this order:

```sql
-- 1. Database and schemas  (WARNING: drops DataWarehouse if it exists)
:r scripts/init_database.sql

-- 2. Bronze
:r scripts/bronze/create_tables.sql
EXEC bronze.load_bronze;

-- 3. Silver
:r scripts/silver/create_tables.sql
EXEC silver.load_silver;

-- 4. Gold (run each of the three view scripts)
```

Then run the scripts in `scripts/tests/` — every query marked *"Expectation: No Result"* should return zero rows.

Loads are **full loads**: each table is truncated before it is reloaded, so the whole pipeline can be re-run at any time.

## Tech stack

SQL Server Express · SSMS · T-SQL (DDL, stored procedures, `BULK INSERT`, window functions) · draw.io · Git

## Credits

Built by following the [SQL Data Warehouse from Scratch](https://www.youtube.com/watch?v=9GVqKuTVANE) tutorial by Data With Baraa. Documentation and modifications are my own.
