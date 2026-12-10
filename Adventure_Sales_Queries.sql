/* =====================================================================
   AdventureWorks Sales & Customer Analysis - SQL scripts
   Run top to bottom in SQL Server (SSMS). GO separates batches, because
   CREATE VIEW must be the first statement in its batch.
   CREATE OR ALTER makes the script safe to re-run.

   Prerequisite: the CSV files in Raw_Data are imported as tables named
   Works_<file name>, for example Works_Sales_Data_2020,
   Works_Product_Lookup, Works_Customer_Lookup.
   ===================================================================== */


/* ---------------------------------------------------------------------
   1. Combine Sales_Data_2020, 2021 and 2022 into one view
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW vw_Sales_All AS
SELECT * FROM Works_Sales_Data_2020
UNION ALL
SELECT * FROM Works_Sales_Data_2021
UNION ALL
SELECT * FROM Works_Sales_Data_2022;
GO

-- Row count check: ExpectedTotal and ActualTotal should match (56,046)
SELECT
    (SELECT COUNT(*) FROM Works_Sales_Data_2020) +
    (SELECT COUNT(*) FROM Works_Sales_Data_2021) +
    (SELECT COUNT(*) FROM Works_Sales_Data_2022) AS ExpectedTotal,
    (SELECT COUNT(*) FROM vw_Sales_All) AS ActualTotal;
GO


/* ---------------------------------------------------------------------
   2. Join checks: sales whose key has no match in a lookup table
      (all three should return 0)
   --------------------------------------------------------------------- */
SELECT COUNT(*) AS MissingProduct
FROM vw_Sales_All v
LEFT JOIN Works_Product_Lookup p ON v.ProductKey = p.ProductKey
WHERE p.ProductKey IS NULL;

SELECT COUNT(*) AS MissingCustomer
FROM vw_Sales_All v
LEFT JOIN Works_Customer_Lookup c ON v.CustomerKey = c.CustomerKey
WHERE c.CustomerKey IS NULL;

SELECT COUNT(*) AS MissingTerritory
FROM vw_Sales_All v
LEFT JOIN Works_Territory_Lookup t ON v.TerritoryKey = t.SalesTerritoryKey
WHERE t.SalesTerritoryKey IS NULL;
GO


/* ---------------------------------------------------------------------
   3. Intermediate view: sales with product cost, price, revenue, profit
      (superseded by vw_sales_full below, kept to show the build-up)
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW Order_Profit_Revenue AS
SELECT
    v.OrderDate,
    v.OrderNumber,
    v.CustomerKey,
    v.TerritoryKey,
    v.ProductKey,
    v.OrderQuantity,
    ROUND(p.ProductCost, 2)  AS ProductCost,
    ROUND(p.ProductPrice, 2) AS ProductPrice,
    ROUND(v.OrderQuantity * p.ProductPrice, 2) AS Revenue,
    ROUND(v.OrderQuantity * (p.ProductPrice - p.ProductCost), 2) AS Profit
FROM vw_Sales_All AS v
LEFT JOIN Works_Product_Lookup AS p
    ON v.ProductKey = p.ProductKey;
GO


/* ---------------------------------------------------------------------
   4. Main analysis view: one wide table (product, customer, territory,
      subcategory and category joined to every sale).
      LEFT JOIN keeps every sale even if a lookup key has no match.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW vw_sales_full AS
SELECT
    v.OrderDate,
    v.OrderNumber,
    v.CustomerKey,
    v.TerritoryKey,
    v.ProductKey,
    v.OrderQuantity,
    p.ProductName,
    ROUND(p.ProductCost, 2)  AS ProductCost,
    ROUND(p.ProductPrice, 2) AS ProductPrice,
    ROUND(v.OrderQuantity * p.ProductPrice, 2) AS Revenue,
    ROUND(v.OrderQuantity * (p.ProductPrice - p.ProductCost), 2) AS Profit,
    c.FirstName,
    c.LastName,
    c.Gender,
    c.AnnualIncome,
    c.EducationLevel,
    c.MaritalStatus,
    t.Region,
    t.Country,
    t.Continent,
    sc.SubcategoryName,
    cat.CategoryName
FROM vw_Sales_All AS v
LEFT JOIN Works_Product_Lookup AS p
    ON v.ProductKey = p.ProductKey
LEFT JOIN Works_Customer_Lookup AS c
    ON v.CustomerKey = c.CustomerKey
LEFT JOIN Works_Territory_Lookup AS t
    ON v.TerritoryKey = t.SalesTerritoryKey
LEFT JOIN Works_Product_Subcategories_Lookup AS sc
    ON p.ProductSubcategoryKey = sc.ProductSubcategoryKey
LEFT JOIN Works_Product_Categories_Lookup AS cat
    ON sc.ProductCategoryKey = cat.ProductCategoryKey;
GO


/* ---------------------------------------------------------------------
   5. Supporting view: returns joined to product, category and territory
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW vw_returns_full AS
SELECT
    r.ReturnDate,
    r.ReturnQuantity,
    p.ProductName,
    cat.CategoryName,
    sc.SubcategoryName,
    t.Region,
    t.Country
FROM Works_Returns_Data r
LEFT JOIN Works_Product_Lookup p
    ON p.ProductKey = r.ProductKey
LEFT JOIN Works_Territory_Lookup t
    ON r.TerritoryKey = t.SalesTerritoryKey
LEFT JOIN Works_Product_Subcategories_Lookup sc
    ON p.ProductSubcategoryKey = sc.ProductSubcategoryKey
LEFT JOIN Works_Product_Categories_Lookup cat
    ON sc.ProductCategoryKey = cat.ProductCategoryKey;
GO


/* ---------------------------------------------------------------------
   6. Supporting view: discount rate by year with category name
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW vw_discounts_full AS
SELECT TOP 100
    d.Year,
    c.CategoryName,
    d.DiscountRate
FROM Works_Discounts d
LEFT JOIN Works_Product_Categories_Lookup c
    ON d.ProductCategoryKey = c.ProductCategoryKey
ORDER BY d.Year;
GO


/* ---------------------------------------------------------------------
   7. Business-question queries
   --------------------------------------------------------------------- */

-- 7.1 Revenue and profit by year and category
CREATE OR ALTER VIEW vw_total_rev_prof_bycategory AS
SELECT TOP 100
    YEAR(OrderDate) AS SalesYear,
    CategoryName,
    ROUND(SUM(Revenue), 2) AS TotalRevenue,
    ROUND(SUM(Profit), 2)  AS TotalProfit
FROM vw_sales_full
GROUP BY YEAR(OrderDate), CategoryName
ORDER BY SalesYear, CategoryName;
GO

-- 7.2 Top 10 products by total revenue
SELECT TOP 10
    ProductName,
    ROUND(SUM(Revenue), 2) AS TotalRevenue
FROM vw_sales_full
GROUP BY ProductName
ORDER BY TotalRevenue DESC;
GO

-- 7.3 Revenue by region
SELECT
    Region,
    ROUND(SUM(Revenue), 2) AS TotalRevenue
FROM vw_sales_full
GROUP BY Region
ORDER BY TotalRevenue DESC;
GO

-- 7.4 Return rate by category (units returned / units sold)
WITH sold AS (
    SELECT CategoryName, SUM(OrderQuantity) AS Total_Sold
    FROM vw_sales_full
    GROUP BY CategoryName
),
returned AS (
    SELECT CategoryName, SUM(ReturnQuantity) AS Total_Returned
    FROM vw_returns_full
    GROUP BY CategoryName
)
SELECT
    s.CategoryName,
    s.Total_Sold,
    ISNULL(r.Total_Returned, 0) AS Total_Returned,
    ROUND(100.0 * ISNULL(r.Total_Returned, 0) / s.Total_Sold, 2) AS Return_Rate_Pct
FROM sold s
LEFT JOIN returned r ON s.CategoryName = r.CategoryName
ORDER BY Return_Rate_Pct DESC;
GO

-- 7.5 Return rate by product (summarise each side first, then combine)
WITH sold AS (
    SELECT ProductName, SUM(OrderQuantity) AS Total_Sold
    FROM vw_sales_full
    GROUP BY ProductName
),
returned AS (
    SELECT ProductName, SUM(ReturnQuantity) AS Total_Returned
    FROM vw_returns_full
    GROUP BY ProductName
)
SELECT
    s.ProductName,
    s.Total_Sold,
    ISNULL(r.Total_Returned, 0) AS Total_Returned,
    ROUND(100.0 * ISNULL(r.Total_Returned, 0) / s.Total_Sold, 2) AS Return_Rate_Pct
FROM sold s
LEFT JOIN returned r ON s.ProductName = r.ProductName
ORDER BY Return_Rate_Pct DESC;
GO
