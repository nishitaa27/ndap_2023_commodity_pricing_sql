--1. Data Quality and Coverage Audit

select
count(*) as total_rows,
count(DISTINCT State) as total_states,
count(DISTINCT Market_Name) as total_markets,
count(DISTINCT Commodity_Name) as total_commodities,
MIN(Market_Date) as min_date,
Max(Market_Date) as max_date,
SUM((CASE WHEN Modal_Price is NULL OR
Modal_Price <= 0 OR 
Min_Price > Max_Price THEN 1  ELSE 0 END))
AS bad_price_rows
from Clean_Commodity_Market_Price_2023

--2. Price Volatility and Spread
SELECT
TOP 15
Commodity_Name,
Count(*) AS total_records,
ROUND(AVG(Modal_Price),2) AS avg_modal_price,
ROUND(AVG(Max_Price - Min_Price),2) AS avg_spread,
CAST(100.0 * SUM(CASE WHEN
(Max_Price - Min_Price) > 0.3 * Modal_Price
THEN 1 ELSE 0 END)
/ COUNT(*)
AS DECIMAL(10,2))
AS high_volatility_pct
FROM Clean_Commodity_Market_Price_2023
WHERE Modal_Price > 0 AND Min_Price <= Max_Price
GROUP BY Commodity_Name
HAVING COUNT(*) >= 1000
ORDER BY avg_spread DESC
/* I calculated total records, avg modal price, avg spread and high_volatility_pct per commodity
name where count is greater than 1000.
1. Dry Chillies and Chili Red have the highest daily price gaps and stay risky -60% of the time - bad for daily
spot buying.
2. Tender Coconut is most unstable as its spread is almost as big as avg price.
3. Big ruppee gap doesn't means risk. Black pepper is mostly stable at 4.3 percent. 
*/

--3. Monthly Tomato Price Trend and Seasonability

SELECT
MONTH(Market_Date) AS month_num,
COUNT(*) AS total_records,
CAST(AVG(Modal_Price) AS DECIMAL(10,2)) as avg_modal_price,
MIN(Modal_Price) AS min_market_price,
MAX(Modal_Price) AS max_market_price
FROM Clean_Commodity_Market_Price_2023
WHERE Commodity_Name = 'Tomato'
AND Market_Date < '2023-11-01'
GROUP BY MONTH(Market_Date)
ORDER BY month_num ASC

SELECT TOP 5
MONTH(Market_Date) AS Month_num,
State,District, Market_Name, Market_Date, Variety, Modal_Price
FROM Clean_Commodity_Market_Price_2023
WHERE Commodity_Name = 'Tomato'

ORDER BY Modal_Price DESC

SELECT
State,
MAX(Modal_Price) as max_modal_price,
COUNT(*) AS suspicious_rec
FROM Clean_Commodity_Market_Price_2023
WHERE Commodity_Name = 'Tomato'
AND Modal_Price > 20000
GROUP BY State
ORDER BY suspicious_rec DESC
/*There are 92 suspicious rows for Tomato above 20000/ quintolacross 7 states. 
88 of 92 come from Bihar, Kerela and Meghalaya.
 

I calculated total records, avg modal price, min and max market price according to modal price aggregated
by month.
1. Avg modal price of tomato is highest in August and lowest in April.
2. A good stoarage technique can contribute in maintaining avg price over months.
3. There's anomaly in data of bihar in aug month. It's in lakhs bt actually it was around 20 k.
*/

--Updated Tomato Price Trend

SELECT
DATENAME(month,(Market_Date)) AS month_name,
COUNT(*) AS total_records,
CAST(AVG(Modal_Price) AS DECIMAL(10,2)) as avg_modal_price,
MIN(Modal_Price) AS min_market_price,
MAX(Modal_Price) AS max_market_price
FROM Clean_Commodity_Market_Price_2023
WHERE Commodity_Name = 'Tomato'
AND Market_Date < '2023-11-01'
AND Modal_Price < 20000
GROUP BY DATENAME(month,(Market_Date)), MONTH(Market_Date)
ORDER BY MONTH(Market_Date) ASC

/*
Q3 Insights — Monthly Tomato Price Trend (Jan–Oct 2023, excluding partial Nov)
1. Seasonality: Avg modal price was lowest in April (₹1,307.64/quintal) and peaked
   in August (₹8,121.83/quintal after filtering Modal_Price < 20000).
2. Outlier Impact: Extreme entries (>₹20,000 — 92 rows across 7 states, 88 from
   Bihar, Kerala & Meghalaya, max ₹1,87,000) inflated August's raw average to
   ₹10,664.61. Filtering < 20000 (96 rows total, incl. 4 at exactly ₹20,000)
   reduced August's average by 23.8% (₹2,542.78/quintal).
3. Hidden Data Gaps:
   - February is completely missing for Tomato.
   - Reporting volume dropped ~84% from July (12,001 rows) to Aug–Sep (~1,970
     rows/month), making Aug–Sep averages less representative.
   - Suspicious low-end entries still exist (e.g., ₹25/quintal in June).
*/

--4. Same-Day Regional Sourcing Arbitrage
select top 15
a.State, a.District,
a.Market_Name as market_1,
a.Modal_Price as price_1,
b.Market_Name as market_2,
b.Modal_Price as price_2,
(a.Modal_Price - b.Modal_Price) as price_gap
from Clean_Commodity_Market_Price_2023 a
JOIN Clean_Commodity_Market_Price_2023 b
on a.District = b.District 
and a.State = b.State
and a.Modal_Price > b.Modal_Price
and a.Commodity_Name = b.Commodity_Name
and a.Market_Date = b.Market_Date
and a.Market_Name <> b.Market_Name

where a.Market_Date = '2023-07-15'
and a.Commodity_Name = 'Tomato'
order by price_gap desc

/* The table has 2.44 million rows, no indexes and nvarchar(max) text columns.direct join forces sql server to go through millions of rows just find a few hundred tomato rows from '2023-07-15'
An index is like a book's index—it helps SQL jump straight to the rows you want without reading the entire table.
*/

with a as(
select
State, District, Market_Name, Modal_Price
from Clean_Commodity_Market_Price_2023
where 
Commodity_Name = 'Tomato'
and Market_Date = '2023-07-15'
)
select top 15
a.State, a.District,
a.Market_Name as market_1,
a.Modal_Price as price_1,
b.Market_Name as market_2,
b.Modal_Price as price_2,
(a.Modal_Price - b.Modal_Price) as price_gap
from a
JOIN a b
on a.District = b.District 
and a.State = b.State
and a.Modal_Price > b.Modal_Price
and a.Market_Name <> b.Market_Name
order by price_gap desc

/*An extreme gap like ₹1,300 vs. ₹12,000 inside the same district isn't realistic because intra-district trade would quickly equalize prices—it's likely a data-entry typo, stale price, or wrong unit instead of per-quintal. 
Stale price means outdated old price like one has copied older price instead of entering the actual current rate
*/

--5. Inactive / Missing Markets

SELECT distinct
State, District, Market_Name
from Clean_Commodity_Market_Price_2023
where Market_Date >= '2023-06-01'
and Market_Date <= '2023-06-30'

EXCEPT

SELECT distinct
State, District, Market_Name
from Clean_Commodity_Market_Price_2023
where Market_Date >= '2023-10-01'
and Market_Date <= '2023-10-31'
order by State, District, Market_Name asc

--Markets inactive in Oct
SELECT 
State, District, Market_Name
from Clean_Commodity_Market_Price_2023
group by State, District, Market_Name
having sum(case when 
Market_Date >= '2023-10-01'
and Market_Date <= '2023-10-31' then 1 else 0 end) = 0 
order by State, District, Market_Name asc

--It's taking almost a minute to exevute due to nvarchar(max) with zero indexes

/* total unique mandis = 2455, active in june = 2028, active in oct = 2117, 338 missing in oct
152 june mandis dropped off in oct. bt 241 others become active(+89 in oct) due to seasonal rotation,
not shutdown.
27 market names repeat
*/

--Shrinking NVARCHAR(MAX) TO NVARCHAR(150), adding a column store index

ALTER TABLE Clean_Commodity_Market_Price_2023 ALTER COLUMN State NVARCHAR(150);
ALTER TABLE Clean_Commodity_Market_Price_2023 ALTER COLUMN District NVARCHAR(150);
ALTER TABLE Clean_Commodity_Market_Price_2023 ALTER COLUMN Market_Name NVARCHAR(150);
ALTER TABLE Clean_Commodity_Market_Price_2023 ALTER COLUMN Commodity_Name NVARCHAR(150);
CREATE CLUSTERED COLUMNSTORE INDEX CCI_Clean_Commodity_Market_Price_2023
ON Clean_Commodity_Market_Price_2023;

--6. Cheapest Sourching Markets per State
with a as(
select
State, 
Market_Name,
count(*) as total_records,
cast(avg(Modal_Price) as decimal(10,2)) as avg_modal_price
from Clean_Commodity_Market_Price_2023
where Commodity_Name = 'Tomato' and Modal_Price > 0 and Modal_Price <= 20000
group by State, Market_Name
having count(*) >= 10
),
b as
(
select
State, 
Market_Name, 
total_records, 
avg_modal_price,
DENSE_RANK() over( partition by state order by avg_modal_price asc) as price_rank
from a
)
select
State, 
Market_Name, 
total_records, 
avg_modal_price,
price_rank
from b
where price_rank <= 3
order by State asc, price_rank asc, Market_Name asc

/* Visoli (UP) is the cheapest (₹300/quintal, 11 records); Car Nicobar (A&N) is the costliest (₹12,047.62/quintal, 21 records) due to island freight costs.
Record counts vary widely (10 to 201), so comparing markets directly isn't fully fair—low-record mandis may have skipped expensive months like Jul–Aug.
Within-state gaps vary: MP's top 3 are tightly grouped (₹481–₹500), while Maharashtra jumps sharply (₹564 to ₹1,651).
Island and Northeast states (A&N, Nagaland, Meghalaya, Sikkim) stay way costlier even at Rank #1 because of tough terrain and transport.
*/

--7. M-O-M Commodity Price Spikes
with a as(
select
Commodity_Name, 
MONTH(Market_Date) as month_num, 
cast(AVG(Modal_Price) as decimal(10,2)) as avg_modal_price
from Clean_Commodity_Market_Price_2023
where Market_Date < '2023-11-01' and Modal_Price > 0 
group by Commodity_Name, MONTH(Market_Date)
), 
b as
(
select
Commodity_Name,
month_num,
avg_modal_price,
LAG(avg_modal_price) over(partition by Commodity_Name order by month_num) 
as prev_month_avg
from a
)
select
Commodity_Name,
month_num,
avg_modal_price,
prev_month_avg,
CAST(100.0 * 
    (avg_modal_price - prev_month_avg)
    /
    nullif(prev_month_avg,0) as decimal(10,2)) as mom_pct_change
from b
where CAST(100.0 * 
    (avg_modal_price - prev_month_avg)
    /
    nullif(prev_month_avg,0) as decimal(10,2)) > 20
order by mom_pct_change desc

/* 
There is drastic change in avg modal price due to wrong scale per unit resulting in higher percentage change. There could be
possibly be a typo in data entry. */

with a as(
select
Commodity_Name, 
MONTH(Market_Date) as month_num, 
cast(AVG(Modal_Price) as decimal(10,2)) as avg_modal_price
from Clean_Commodity_Market_Price_2023
where Market_Date < '2023-11-01' and 
Modal_Price > 0 
group by Commodity_Name, MONTH(Market_Date)
having count(*) > 100
), 
b as
(
select
Commodity_Name,
month_num,
lag(month_num) over(partition by Commodity_Name order by month_num) as prev_month_num,
avg_modal_price,
LAG(avg_modal_price) over(partition by Commodity_Name order by month_num) as prev_month_avg
from a
),
c as
(
select
Commodity_Name,
month_num,
prev_month_num,
avg_modal_price,
prev_month_avg,
CAST(100.0 * 
    (avg_modal_price - prev_month_avg)
    /
    nullif(prev_month_avg,0) as decimal(10,2))
    as mom_pct_change
from b
)
select
Commodity_Name,
month_num,
avg_modal_price,
prev_month_avg,
mom_pct_change
from c
where mom_pct_change >20 and mom_pct_change < 300
and month_num - prev_month_num = 1
order by mom_pct_change desc


/*After filtering out low-volume months (>100 rows), non-consecutive months, and extreme >300% jumps, real supply shocks stood out. Fresh vegetables—especially during June–July monsoon onset—drove most spikes, led by Tomato jumping 3 straight months (June +75.01%, July +213.27%, August +46.83%; August still includes raw Bihar outliers).*/

--8. 7-Day Rolling Avg Price
with a as(
select 
Market_Date, 
CAST(AVG(Modal_Price) AS decimal(10,2)) as daily_avg_price
from Clean_Commodity_Market_Price_2023
where Commodity_Name = 'Tomato' and State = 'Delhi' and Market_Name = 'Azadpur'
and Modal_Price > 0 and Modal_Price <= 20000
group by Market_Date
),b as
(
select
Market_Date,
daily_avg_price,
CAST(AVG(daily_avg_price) OVER (
    ORDER BY Market_Date
    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) 
    AS decimal(10,2))
    as rolling_7d_avg
from a
)
select
Market_Date,
daily_avg_price,
rolling_7d_avg
FROM b
order by Market_Date ASC

/* There's a significant gap in daily_avg_price
because of those big gaps (Jan 23 → Mar 4 and Jul 21 → Aug 10 → Sep 26), ROWS BETWEEN 6 PRECEDING AND CURRENT ROW is really a 7-reported-day rolling average, not a true 7-calendar-day average. That's why Sep 26 (₹1,269) still shows ₹5,910.71 dragged up by July–August!*/   