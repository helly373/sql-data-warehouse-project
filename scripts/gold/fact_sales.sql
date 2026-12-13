/*
===============================================================================
View: gold.fact_sales
===============================================================================
Purpose:
    Sales fact table for the Gold layer. Each sales order line is linked to the
    product and customer dimensions through their surrogate keys, so analysts
    can join facts to dimensions with simple key columns.

Grain:
    One row per sales order line (order number + product).

Sources:
    silver.crm_sales_details   - transactions (dates, sales, quantity, price)
    gold.dim_products          - gives product_key  (joined on sls_prd_key = product_number)
    gold.dim_customers         - gives customer_key (joined on sls_cust_id = customer_id)

Business rules:
    - Business keys (product number, customer ID) are replaced by the
      surrogate keys from the dimensions.
    - LEFT JOINs keep every sales row, even if the product or customer is not
      found. Unmatched rows show NULL keys (see checks below).

Usage:
    SELECT * FROM gold.fact_sales;
===============================================================================
*/

CREATE OR ALTER VIEW gold.fact_sales AS
SELECT 
	sd.sls_ord_num AS order_number,
	pr.product_key,
	cm.customer_key,
	sd.sls_order_dt AS order_date,
	sd.sls_ship_dt AS shipping_date,
	sd.sls_due_dt AS due_date,
	sd.sls_sales AS sales_amount,
	sd.sls_quantity AS quantity,
	sd.sls_price AS price
FROM silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customers cm
ON sd.sls_cust_id = cm.customer_id;