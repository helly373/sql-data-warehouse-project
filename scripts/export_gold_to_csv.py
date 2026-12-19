import pandas as pd, pyodbc

connection = pyodbc.connect(
    "DRIVER={ODBC Driver 17 for SQL Server}; SERVER=localhost;"
    "DATABASE=DataWarehouse;Trusted_Connection=yes;"
)
for name in ["dim_customers", "dim_products", "fact_sales"]:
    df = pd.read_sql(f"SELECT * FROM gold.{name}", connection)
    df.to_csv(rf"D:\Data Analysis\SQL Data Warehouse Project\datasets\{name}.csv",
              index=False, encoding="utf-8")