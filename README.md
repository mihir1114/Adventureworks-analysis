# AdventureWorks Sales & Customer Analysis

An end-to-end **SQL → Python → Power BI** analysis of the AdventureWorks sales data (January 2020 to June 2022): sales trends, profitability, customer behaviour, returns and the effect of discounts on margin.

## Dashboard preview

| | |
|---|---|
| ![Sales overview](screenshots/page1_sales_overview.png) | ![Customer insights](screenshots/page2_customer_insights.png) |
| **Page 1: Sales Overview** | **Page 2: Customer Insights** |
| ![Returns](screenshots/page3_returns.png) | ![Discounts and margin](screenshots/page4_discounts_margin.png) |
| **Page 3: Returns** | **Page 4: Discounts and Margin (Bikes)** |

## Business questions

1. How did revenue and profit change from 2020 to 2022, and is there seasonality?
2. Which categories, products and regions drive revenue?
3. Do customer income, education, marital status or gender relate to spending?
4. Which products and categories are returned most often?
5. How did discounts change, and what did they do to margin?
6. Are there unusually large orders?

## Tools

- **SQL Server**: data import, cleaning, joins and reusable views
- **Python** (Pandas, NumPy, Matplotlib, SQLAlchemy, pyodbc): segmentation, trends, returns, discounts, outliers, correlation
- **Power BI** (DAX): four-page interactive dashboard

## Dataset

The AdventureWorks sample data (a fictional company), provided as 11 CSV files: sales for 2020, 2021 and 2022 (56,046 order lines in 25,164 orders), plus customer, product, subcategory, category, territory, calendar, returns and discount tables.

## How the project works

1. **SQL.** The raw CSVs are imported as tables named `Works_<file name>`. Yearly sales tables are combined with `UNION ALL`, then joined to the lookup tables (all `LEFT JOIN`, so no sale is dropped) to build `vw_sales_full`. Returns and discounts, which are not recorded per order, get their own views: `vw_returns_full` and `vw_discounts_full`.
2. **Python.** The views are loaded with `pd.read_sql()`. The notebook covers customer segmentation, monthly trends, return rates, estimated net revenue and margin after discounts, outlier detection (IQR) and a correlation check. Results are exported to CSV.
3. **Power BI.** The exported CSVs and a Calendar table feed the dashboard, with DAX measures for revenue, profit, margin, net margin and return rate.

## Key findings

1. **Scale.** Revenue is $24.9M at list price with $10.5M profit (about 42% margin). Bikes make up about 95% of revenue.
2. **Growth.** Monthly revenue rose from about $0.6M in early 2020 to about $1.8M by mid-2022, with a sharp jump in July 2021 when the bike range roughly doubled (about 31 to 60 products) and Accessories and Clothing first appeared.
3. **Falling average price.** Average revenue per bike sale fell by about half. The catalogue turned over each year: 13 models were retired in June 2020 and 15 in June 2021 (average price $2,168), replaced by cheaper ones (about $1,287 average for the models still selling at the end).
4. **Customers.** Spend per order line rises with income ($375, $437, $564 for Low, Medium, High). Medium income brings in the most in total ($13.7M) because it is the largest group. Income is a weak predictor of any single purchase (correlation 0.07). Single customers spend more per line than married customers ($477 vs $418).
5. **Returns.** The overall return rate is 2.17% (1,828 of 84,174 units). Bikes (3.08%) and Helmets (3.12%) are above average. Small subcategories such as Shorts and Vests rank high but on too few sales to be reliable.
6. **Discounts and margin.** Bikes discounts rose from 5% to 15% to 35%. Estimated net margin on Bikes fell from 37% to 31% to 9% (across all categories: 37%, 33%, 14%). Estimated monthly net profit on Bikes in the first half of 2022 was about 56% below 2021 despite much higher volume.
7. **Data quality.** No unusually large orders were found: the largest order was $3,578, below the outlier threshold of about $5,074.

## Suggested actions

- Review the depth of Bikes discounts. With product cost at about 59% of list price, a discount above about 41% makes a sale unprofitable.
- Investigate quality and fit for Bikes and Helmets, given their return rates.
- Grow Accessories, which has the highest margin (about 62%) but a small share of revenue.
- Target upsell offers at the High income segment.

## Limitations

- AdventureWorks is fictional, so the results describe patterns in this data, not real-world causes.
- Revenue and profit are at list price. Net figures are **estimates** that apply the yearly category discount rate to every order. Profit is revenue minus product cost only.
- The data ends in June 2022, so 2022 covers six months.
- All averages are per order line, not per order.
- Returns are not linked to specific orders. Accessories and Clothing launched in July 2021, so their return rates may be understated.
- Some subcategories have small sample sizes. Associations shown (income, discounts, volume) do not prove cause.

## Repository structure

```
adventureworks-analysis/
|-- README.md
|-- Raw_Data/                       the 11 original CSV files
|-- Exported_Data/                  CSVs created by the notebook (sales_enriched.csv and summaries)
|-- Adventure_Sales_Queries.sql     SQL views and business-question queries
|-- adventureworks_analysis.ipynb   Python analysis notebook
|-- Adventure.pbix                  Power BI dashboard
`-- screenshots/                    one image per dashboard page
```

## How to reproduce

1. Import the files in `Raw_Data` into SQL Server as tables named `Works_<file name>` (for example `Works_Sales_Data_2020`). Convert the date columns to `DATE` (check each file's date format first).
2. Run `Adventure_Sales_Queries.sql` in SQL Server Management Studio, top to bottom.
3. Open the notebook, set your server and database names in the connection string, and run all cells. The last cell writes the CSV files; keep them in `Exported_Data`.
4. Open `Adventure.pbix` in Power BI Desktop. It reads the CSVs from a local path, so go to **Transform data → Data source settings** and point each source to the files in `Exported_Data`.

## Author

Mihir Mohanty | [https://www.linkedin.com/in/mihir-mohanty-73443133b]