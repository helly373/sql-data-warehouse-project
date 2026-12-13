# SQL Server Data Warehouse (Medallion Architecture)

A data warehouse built in SQL Server (T-SQL) that loads raw data from two source systems (CRM and ERP), cleans and standardises it, and exposes a star schema ready for analysis. Data flows through three layers: **Bronze** (raw), **Silver** (cleaned), and **Gold** (business-ready).

---

## Architecture

![Data Architecture](docs/Diagrams/Data%20Architecture.jpg)

| Layer | Object type | Purpose |
|---|---|---|
| **Bronze** | Tables | Raw data loaded exactly as received from the source systems. No changes. |
| **Silver** | Tables | Cleaned, deduplicated and standardised data. Loaded by the stored procedure `silver.load_silver`. |
| **Gold** | Views | Business-ready star schema: two dimensions and one fact table. |

---

## Data Sources

| System | Table | Content |
|---|---|---|
| CRM | `crm_cust_info` | Customer details |
| CRM | `crm_prd_info` | Product details and price history |
| CRM | `crm_sales_details` | Sales transactions |
| ERP | `erp_cust_az12` | Customer birthdate and gender |
| ERP | `erp_loc_a101` | Customer country |
| ERP | `erp_px_cat_g1v2` | Product categories |

---

## Silver Layer: Key Transformations

| Table | What is cleaned |
|---|---|
| `crm_cust_info` | Removes rows without an ID; keeps the latest record per customer (`ROW_NUMBER`); trims names; converts marital status and gender codes to readable values. |
| `crm_prd_info` | Splits the product key into category ID and product key; replaces missing cost with 0; converts product line codes to names; rebuilds each product's end date from the next version's start date (`LEAD`). |
| `crm_sales_details` | Converts integer dates (YYYYMMDD) to `DATE`, setting invalid ones to NULL; recalculates sales and price when they are missing or inconsistent. |
| `erp_cust_az12` | Removes the `NAS` prefix from customer IDs; sets future birthdates to NULL; standardises gender values. |
| `erp_loc_a101` | Removes `-` from customer IDs; converts country codes to full names; replaces blanks with `n/a`. |
| `erp_px_cat_g1v2` | Loaded as is (data already clean). |

The load procedure prints progress messages, rows loaded and duration per table, and reports errors.

---

## Gold Layer: Data Model

A star schema with one fact table and two dimensions:

![Data Model](docs/Diagrams/Data_model.jpg)

| Object | Grain | Notes |
|---|---|---|
| `gold.dim_customers` | One row per customer | Combines CRM and ERP data. CRM is the master for gender; ERP is used only when CRM is unknown. |
| `gold.dim_products` | One row per product (current version) | Historical versions are filtered out. Includes category from the ERP table. |
| `gold.fact_sales` | One row per sales order line | Links to both dimensions through surrogate keys. |

Full column definitions are in the [Data Catalog](docs/data_catalog.md).

---

## Data Quality Checks

SQL scripts validate each layer. Queries marked "Expectation: No Result" must return zero rows.

- **Silver:** duplicate or NULL keys, unwanted spaces, standardised values, invalid dates, date order (end date not before start date), one current row per product.
- **Gold:** duplicate customers and products, products without a category, orphan keys between the fact table and the dimensions, and row count reconciliation between Silver and `fact_sales`.

---

## Repository Structure

```
[ADJUST TO MATCH YOUR REPO]
├── datasets/              source CRM and ERP files
├── docs/
│   └── data_catalog.md    column-level documentation for the Gold layer
├── scripts/
│   ├── bronze/            Bronze tables (and load, if included)
│   ├── silver/            Silver DDL and silver.load_silver procedure
│   └── gold/              Gold views
├── tests/                 data quality check scripts
└── README.md
```

---

## How to Run

Requirements: SQL Server and SQL Server Management Studio (SSMS).

1. Create the database and the `bronze`, `silver` and `gold` schemas.
2. Create the Bronze tables and load the bronze layer by.. 
    ```sql
    EXEC bronze.load_bronze;
    ```
3. Create the Silver tables and load the Silver layer by..
   ```sql
   EXEC silver.load_silver;
   ```
   Progress messages appear in the **Messages** tab in SSMS.
4. Create the Gold views. [SCRIPT NAME]
5. Run the quality check scripts and confirm the "No Result" queries return nothing.

---

## Design Decisions and Limitations

- **Full reload:** each run truncates and reloads the Silver tables. There is no incremental loading yet.
- **Current products only:** `dim_products` keeps only the latest version of each product, so past price changes cannot be analysed from the Gold layer.
- **Surrogate keys** are generated with `ROW_NUMBER()` in the views, so they can change if new customers or products are added.
- **Gold objects are views,** so they always reflect the latest Silver data but are recalculated on every query.

---

## Tools

SQL Server · T-SQL · SSMS · Git/GitHub

---
## Credits
Built by following the [SQL Data Warehouse from Scratch](https://www.youtube.com/watch?v=9GVqKuTVANE) tutorial by Data With Baraa. Documentation and modifications are my own.


## Author

**Helly Chauhan**: [LinkedIn](https://www.linkedin.com/in/hellychauhan)