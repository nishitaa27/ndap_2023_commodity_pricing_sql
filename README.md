# NDAP 2023 Commodity Pricing Analysis (SQL)

I used MS SQL Server (SSMS) to dig into 2.44 million rows of 2023 Indian mandi price data from NITI Aayog's NDAP portal (Dataset #6123). Mainly wanted to see price trends, sudden jumps, missing markets, and how messy the raw data actually is.
Data covers Jan 1 to Nov 17, 2023 (Nov is partial). It has 2,443,213 rows across 30 states, 296 commodities, and 2,428 market names (2,455 if you count unique State-District-Market combos). All prices are in ₹ per quintal (100 kg).

![dashboard_preview.png](dashboard_preview.png)

Source: https://ndap.niti.gov.in/dataset/6123?tab=data&filter_id=5807

## Files here
- `01_data cleaning.sql` - data cleaning, resizing columns, and adding an index.
- `02_Analysis_Queries.sql` - all 8 queries (CTEs, self-join, EXCEPT, DENSE_RANK, LAG, and a 7-day rolling average).
- `exports/` - CSV results saved from each query (q1 to q8).

## What stood out in the data

February is completely missing for Tomato. Reporting volume also fell around 84% after July, dropping from 12,001 rows down to roughly 1,970 a month in Aug and Sep.

There were 92 Tomato rows priced above ₹20,000 a quintal, mostly in Bihar, Kerala, and Meghalaya (88 out of 92). When I removed rows at or above ₹20,000, the August average dropped by 23.8% (₹10,664.61 down to ₹8,121.83).

My first month-over-month spike query using LAG() came back with crazy numbers like Hippe Seed up 78,514% and Egg up 12,701%, clearly unit mismatches or typos. After filtering for more than 100 rows, back-to-back months, and under 300% change, Tomato in July was #1 at +213.27% (₹2,318.56 to ₹7,263.28).

Active markets went from 2,028 in June to 2,117 in October, but 152 markets that reported in June were missing in October. Compared to the full year, 338 markets didn't show up in October.

On July 15, 2023, Tomato prices inside the same district had wild gaps, like ₹1,300 vs ₹12,000 in Kendujhar, Odisha. Some of that is probably real local price difference, some looks like stale or wrong entries. I also noticed a few state-tagging mistakes, like Golagokarnath showing up under Assam and Bharuasumerpur under Himachal Pradesh.

For the 7-day rolling average on Azadpur mandi (147 Tomato reporting days), long date gaps like July 21 to Aug 10 to Sep 26 made it clear how missing dates can mess up a trailing average.

## Fixing query speed

My Q4 self-join just kept hanging on the full 2.44M-row table at first. Pre-filtering the date and commodity in a CTE before joining fixed it right away. I also changed the text columns (`State`, `District`, `Market_Name`, `Commodity_Name`) from `NVARCHAR(MAX)` to `NVARCHAR(150)` and added a Clustered Columnstore Index (`CCI_Clean_Market_Price`) so aggregations run faster.

## Next
Making a simple dashboard in Excel and Power BI using the CSVs in `exports/`.
