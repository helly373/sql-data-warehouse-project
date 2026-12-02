# SQL Data Warehouse Project

A data warehouse built in SQL Server using the Medallion architecture (Bronze, Silver, Gold). It consolidates sales data from two source systems (CRM and ERP) into a clean, analytics-ready model.

> **Status:** In progress. Setup and repository structure complete.

## Project Overview

- **Goal:** Build a modern data warehouse that integrates CRM and ERP data for sales analytics and reporting.
- **Sources:** Two systems provided as CSV files (CRM and ERP).
- **Architecture:** Medallion (Bronze, Silver, Gold) inside a SQL Server data warehouse.
- **Load method:** Batch processing, full load (truncate and insert).
- **Consumption (planned):** BI reporting and ad-hoc SQL queries.

## Architecture

![Medallion Architecture](docs/medallion_architecture.png)

| Layer | Purpose | Object type | Transformations |
|---|---|---|---|
| **Bronze** | Raw data, loaded as-is from the source files | Tables | None |
| **Silver** | Cleaned and standardized data | Tables | Cleansing, standardization, normalization, derived columns, enrichment |
| **Gold** | Business-ready data for reporting | Views | Data integration, aggregation, business logic (star schema) |

## Tech Stack

- SQL Server Express, SSMS
- T-SQL (DDL, stored procedures, BULK INSERT)
- Git and GitHub
- Draw.io (architecture diagram), Notion (project planning)

## Repository Structure

```
sql-data-warehouse/
├── datasets/        # Source CSV files (CRM and ERP)
├── docs/            # Architecture diagram, naming conventions, data catalog
├── scripts/
│   ├── init_database.sql
│   ├── bronze/      # DDL and load procedure for the raw layer
│   ├── silver/      # DDL and load procedure for the cleaned layer
│   └── gold/        # Views for the star schema
├── tests/           # Data quality checks
└── README.md
```

## Progress

- [x] Requirements analysis and architecture design
- [x] Naming conventions defined
- [x] Git repository and project structure set up
- [ ] Database and schemas created
- [ ] Bronze layer
- [ ] Silver layer
- [ ] Gold layer (star schema)
- [ ] Documentation (data catalog, data flow diagram)


## How to Run

(Fill in once the scripts work.)
1. Install SQL Server Express and SSMS.
2. Place the CSV files in a folder SQL Server can read and update the paths in the Bronze load script.
3. Run `scripts/init_database.sql`, then the Bronze, Silver and Gold scripts in order.


## Credits

Built by following the [SQL Data Warehouse from Scratch tutorial](https://www.youtube.com/watch?v=9GVqKuTVANE&t=2758s) by DATA WITH BARAA. Documentation and any modifications are my own.
