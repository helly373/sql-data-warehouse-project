# Data Catalog for the Gold Layer

## Overview

The Gold layer is the business-ready layer of the data warehouse. It is built from the cleaned Silver tables and organised as a **star schema**: two dimension views (customers and products) that describe the business, and one fact view (sales) that records the transactions.

All Gold objects are **views**, so they always show the latest Silver data and store no data of their own.

| Object | Type | Grain (one row per...) | Built from |
|---|---|---|---|
| `gold.dim_customers` | Dimension | customer | `silver.crm_cust_info`, `silver.erp_cust_az12`, `silver.erp_loc_a101` |
| `gold.dim_products` | Dimension | product (current version only) | `silver.crm_prd_info`, `silver.erp_px_cat_g1v2` |
| `gold.fact_sales` | Fact | sales order line | `silver.crm_sales_details` |

---

### 1. gold.dim_customers

- **Purpose:** Stores customer details enriched with demographic and geographic data.
- **Columns:**

| Column Name | Data Type | Description |
|---|---|---|
| customer_key | BIGINT | Surrogate key uniquely identifying each customer record in the dimension. Generated in the view and used to join to `fact_sales`. |
| customer_id | INT | Unique numerical identifier assigned to each customer in the CRM system. |
| customer_number | NVARCHAR(50) | Alphanumeric identifier of the customer, used to link CRM and ERP records. |
| first_name | NVARCHAR(50) | The customer's first name, with leading and trailing spaces removed. |
| last_name | NVARCHAR(50) | The customer's last name or family name, with leading and trailing spaces removed. |
| country | NVARCHAR(50) | The country of residence (e.g., 'Germany', 'United States'). 'n/a' when unknown. |
| maritial_Status | NVARCHAR(50) | The marital status of the customer ('Married', 'Single', or 'n/a'). |
| gender | NVARCHAR(50) | The gender of the customer ('Male', 'Female', or 'n/a'). The CRM is the master source; the ERP value is used only when the CRM value is unknown. |
| birthdate | DATE | The date of birth of the customer, formatted as YYYY-MM-DD. NULL when missing or when the source date was in the future. |
| create_date | DATE | The date the customer record was created in the CRM system. |

---

### 2. gold.dim_products

- **Purpose:** Provides information about products and their attributes. Only the **current version** of each product is included; historical versions (older prices) are excluded.
- **Columns:**

| Column Name | Data Type | Description |
|---|---|---|
| product_key | BIGINT | Surrogate key uniquely identifying each product record in the dimension. Generated in the view and used to join to `fact_sales`. |
| product_id | INT | Unique numerical identifier assigned to each product in the CRM system. |
| product_number | NVARCHAR(50) | Structured alphanumeric code of the product (e.g., 'HL-U509-R'), used to link sales to products. |
| product_name | NVARCHAR(50) | Descriptive name of the product, including details such as type and colour. |
| category_id | NVARCHAR(50) | Code of the product's category (e.g., 'AC_HE'), matching the ERP category table. |
| category | NVARCHAR(50) | The broader classification of the product, used to group related products. |
| subcategory | NVARCHAR(50) | A more detailed classification of the product within its category. |
| maintenance | NVARCHAR(50) | Indicates whether the product requires maintenance (e.g., 'Yes', 'No'). |
| cost | INT | The cost or base price of the product. |
| product_line | NVARCHAR(50) | The product line the product belongs to ('Mountain', 'Road', 'Touring', 'Other Sales', or 'n/a'). |
| start_date | DATE | The date the current version of the product became available. |

---

### 3. gold.fact_sales

- **Purpose:** Stores transactional sales data for analytical purposes. Each row is one order line, linked to the product and customer dimensions through their surrogate keys.
- **Columns:**

| Column Name | Data Type | Description |
|---|---|---|
| order_number | NVARCHAR(50) | Unique identifier of the sales order. |
| product_key | BIGINT | Foreign key linking the sale to `gold.dim_products.product_key`. |
| customer_key | BIGINT | Foreign key linking the sale to `gold.dim_customers.customer_key`. |
| order_date | DATE | The date the order was placed. |
| shipping_date | DATE | The date the order was shipped to the customer. |
| due_date | DATE | The date the order payment was due. |
| sales_amount | INT | The total monetary value of the order line (quantity x price). |
| quantity | INT | The number of units ordered. |
| price | INT | The price per unit of the product. |

---

## Relationships

| From (fact) | To (dimension) | Join condition |
|---|---|---|
| `gold.fact_sales.customer_key` | `gold.dim_customers` | `customer_key = customer_key` |
| `gold.fact_sales.product_key` | `gold.dim_products` | `product_key = product_key` |

Each sales row should match exactly one customer and one product. This is verified in the Gold quality checks script.

## Notes

- **Surrogate keys** (`customer_key`, `product_key`) are generated with `ROW_NUMBER()` each time the view is queried. They are consistent within the warehouse but can change if new customers or products are added.
- **Unknown values:** missing text values are shown as 'n/a'; missing dates are NULL.
- **Product history:** `dim_products` holds only the current version of each product, so past price changes cannot be analysed from this view.
