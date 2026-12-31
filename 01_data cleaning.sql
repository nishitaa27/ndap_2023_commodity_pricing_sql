select 
State, District, TRY_CONVERT(DATE, Calendarday) as Market_Date,
Market_Name, Commodity_Name, Variety_Of_Commodities as Variety,
Grade_Standard_Of_Commodity as Grade_Std,
Minimum_Price_For_The_Commodity_In_The_Market_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1
as Min_Price,
Maximum_Price_For_The_Commodity_In_The_Market_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1
as Max_Price,
Modal_Price_For_The_Commodity_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1
as Modal_Price
into Clean_Commodity_Market_Price_2023
from [Commodity Market Price - 2023]
WHERE 
Modal_Price_For_The_Commodity_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1
IS NOT NULL 
AND 
Modal_Price_For_The_Commodity_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1
>0
AND
Minimum_Price_For_The_Commodity_In_The_Market_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1
<=
Maximum_Price_For_The_Commodity_In_The_Market_UOM_INR_Q_IndianRupeesperQuintal_Scaling_Factor_1

SELECT
Market_Date, State, District Market_Name, Commodity_Name, Variety, 
Grade_Std,
COUNT(*) AS Duplicate_Counts
FROM Clean_Commodity_Market_Price_2023
GROUP BY 
Market_Date, State, District, Market_Name, Commodity_Name, Variety, 
Grade_Std
HAVING COUNT(*) > 1

SELECT TOP 10
Commodity_Name,
ROUND(AVG(Max_Price - Min_Price),2) AS Avg_Spread
FROM Clean_Commodity_Market_Price_2023
GROUP BY Commodity_Name
ORDER BY Avg_Spread DESC
